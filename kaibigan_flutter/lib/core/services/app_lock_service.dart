import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A PIN lock for the whole app, kept on this device.
///
/// The PIN is never stored: only a salted, stretched SHA-256 of it, in the
/// platform keystore (Keychain on iOS, Keystore-backed storage on Android).
/// Wrong guesses earn a growing pause, so a 4-digit PIN can't be tried
/// thousands of times in a row.
class AppLockService extends ChangeNotifier {
  AppLockService({
    FlutterSecureStorage? storage,
    DateTime Function()? clock,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _now = clock ?? DateTime.now;

  static const storageKey = 'kaibigan_app_lock_v1';
  static const minPinLength = 4;
  static const maxPinLength = 6;
  static const freeAttempts = 5;
  static const _rounds = 10000;

  /// How long the app may sit in the background before it asks again.
  static const timeoutChoices = <Duration>[
    Duration.zero,
    Duration(minutes: 1),
    Duration(minutes: 5),
  ];

  final FlutterSecureStorage _storage;
  final DateTime Function() _now;

  bool _loaded = false;
  bool _enabled = false;
  bool _locked = false;
  String? _salt;
  String? _hash;
  int _pinLength = minPinLength;
  Duration _timeout = const Duration(minutes: 1);
  int _failedAttempts = 0;
  DateTime? _lockedOutUntil;
  DateTime? _backgroundedAt;

  bool get isLoaded => _loaded;
  bool get isEnabled => _enabled;
  bool get isLocked => _enabled && _locked;
  Duration get timeout => _timeout;

  /// Lets the keypad check the PIN as soon as the last digit is entered.
  int get pinLength => _pinLength;
  int get failedAttempts => _failedAttempts;

  /// Time left before another guess is allowed, or zero.
  Duration get lockoutRemaining {
    final until = _lockedOutUntil;
    if (until == null) return Duration.zero;
    final left = until.difference(_now());
    return left.isNegative ? Duration.zero : left;
  }

  static bool isValidPin(String pin) =>
      pin.length >= minPinLength &&
      pin.length <= maxPinLength &&
      RegExp(r'^[0-9]+$').hasMatch(pin);

  /// Reads the saved lock. A saved lock starts locked: this is a cold start.
  Future<void> load() async {
    try {
      final raw = await _storage.read(key: storageKey);
      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _salt = data['salt'] as String?;
        _hash = data['hash'] as String?;
        _timeout = Duration(seconds: (data['timeout'] as num?)?.toInt() ?? 60);
        _pinLength = (data['length'] as num?)?.toInt() ?? minPinLength;
        _failedAttempts = (data['failed'] as num?)?.toInt() ?? 0;
        final until = data['lockedOutUntil'] as String?;
        _lockedOutUntil = until == null ? null : DateTime.tryParse(until);
        _enabled = _salt != null && _hash != null;
        _locked = _enabled;
      }
    } catch (error) {
      // An unreadable lock must not lock someone out of their own journal
      // forever; it also must not silently drop protection. Treat it as off
      // and say so in the log.
      debugPrint('App lock could not be read: $error');
      _enabled = false;
      _locked = false;
    }
    _loaded = true;
    notifyListeners();
  }

  /// For a keystore that never answers: stop waiting so the app can open.
  /// Without the saved hash there is no way to check a PIN, so the lock is
  /// treated as off for this session and the reason is logged.
  void giveUpLoading() {
    if (_loaded) return;
    debugPrint('App lock did not load in time; continuing without it.');
    _enabled = false;
    _locked = false;
    _loaded = true;
    notifyListeners();
  }

  /// Turns the lock on with [pin], or replaces the PIN when already on.
  Future<bool> setPin(String pin) async {
    if (!isValidPin(pin)) return false;
    final salt = _newSalt();
    _salt = salt;
    _hash = _hashPin(pin, salt);
    _pinLength = pin.length;
    _enabled = true;
    _locked = false;
    _failedAttempts = 0;
    _lockedOutUntil = null;
    await _save();
    notifyListeners();
    return true;
  }

  Future<void> setTimeout(Duration timeout) async {
    _timeout = timeout;
    if (_enabled) await _save();
    notifyListeners();
  }

  /// Checks [pin]. Unlocks on success; counts and pauses on failure.
  Future<bool> unlock(String pin) async {
    if (!_enabled) return true;
    if (lockoutRemaining > Duration.zero) return false;
    if (_matches(pin)) {
      _locked = false;
      _failedAttempts = 0;
      _lockedOutUntil = null;
      await _save();
      notifyListeners();
      return true;
    }
    _failedAttempts++;
    if (_failedAttempts >= freeAttempts) {
      // 30 s, 60 s, 120 s … capped at 15 minutes.
      final steps = _failedAttempts - freeAttempts;
      final seconds = min(30 * pow(2, steps).toInt(), 15 * 60);
      _lockedOutUntil = _now().add(Duration(seconds: seconds));
    }
    await _save();
    notifyListeners();
    return false;
  }

  /// Turns the lock off. Needs the current PIN.
  Future<bool> disable(String pin) async {
    if (!_enabled) return true;
    if (!_matches(pin)) return false;
    await reset();
    return true;
  }

  /// Removes the lock without a PIN. Only for the forgot-PIN paths, which
  /// first sign the person out or erase this device's data.
  Future<void> reset() async {
    _enabled = false;
    _locked = false;
    _salt = null;
    _hash = null;
    _failedAttempts = 0;
    _lockedOutUntil = null;
    await _storage.delete(key: storageKey);
    notifyListeners();
  }

  /// Call when the app leaves the foreground.
  void markBackgrounded() {
    _backgroundedAt ??= _now();
  }

  /// Call when the app returns. Locks if it was away for [timeout] or more.
  void markResumed() {
    final since = _backgroundedAt;
    _backgroundedAt = null;
    if (!_enabled || since == null || _locked) return;
    if (_now().difference(since) >= _timeout) {
      _locked = true;
      notifyListeners();
    }
  }

  bool _matches(String pin) {
    final salt = _salt;
    final hash = _hash;
    if (salt == null || hash == null || !isValidPin(pin)) return false;
    final candidate = _hashPin(pin, salt);
    // Constant-time compare.
    if (candidate.length != hash.length) return false;
    var diff = 0;
    for (var i = 0; i < hash.length; i++) {
      diff |= candidate.codeUnitAt(i) ^ hash.codeUnitAt(i);
    }
    return diff == 0;
  }

  static String _hashPin(String pin, String salt) {
    var digest = sha256.convert(utf8.encode('$salt:$pin')).bytes;
    for (var round = 1; round < _rounds; round++) {
      digest = sha256.convert([...digest, ...utf8.encode(salt)]).bytes;
    }
    return base64Encode(digest);
  }

  static String _newSalt() {
    final random = Random.secure();
    return base64Encode(List<int>.generate(16, (_) => random.nextInt(256)));
  }

  Future<void> _save() async {
    if (!_enabled) return;
    await _storage.write(
      key: storageKey,
      value: jsonEncode({
        'salt': _salt,
        'hash': _hash,
        'timeout': _timeout.inSeconds,
        'length': _pinLength,
        'failed': _failedAttempts,
        if (_lockedOutUntil != null)
          'lockedOutUntil': _lockedOutUntil!.toIso8601String(),
      }),
    );
  }
}
