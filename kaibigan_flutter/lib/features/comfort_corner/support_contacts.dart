import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/offline_mode.dart';

/// One way to reach a hotline: what the person reads and what the phone dials.
class HotlineNumber {
  const HotlineNumber({required this.display, required this.dial});

  final String display;
  final String dial;
}

/// A Philippine crisis or emergency line shown in the Akbay Safety Net.
class Hotline {
  const Hotline({
    required this.id,
    required this.nameEnglish,
    required this.nameFilipino,
    required this.noteEnglish,
    required this.noteFilipino,
    required this.numbers,
  });

  final String id;
  final String nameEnglish;
  final String nameFilipino;
  final String noteEnglish;
  final String noteFilipino;
  final List<HotlineNumber> numbers;
}

/// The single list of hotlines the support screens show.
///
/// The numbers match the crisis reply in `AIService` (911, NCMH 1553 /
/// 0917-899-8727, In Touch 0917-800-1123 / (02) 8893-7603). Change both
/// together. Every number gets its own call button because 1553 does not
/// connect from every mobile network.
class SupportHotlines {
  static const emergency = Hotline(
    id: 'emergency',
    nameEnglish: 'Emergency',
    nameFilipino: 'Emergency',
    noteEnglish: 'If you are in immediate danger',
    noteFilipino: 'Kung nasa agarang panganib ka',
    numbers: [HotlineNumber(display: '911', dial: '911')],
  );

  static const ncmh = Hotline(
    id: 'ncmh',
    nameEnglish: 'NCMH Crisis Hotline',
    nameFilipino: 'NCMH Crisis Hotline',
    noteEnglish: 'National Center for Mental Health · 24/7, free',
    noteFilipino: 'National Center for Mental Health · 24/7, libre',
    numbers: [
      HotlineNumber(display: '1553', dial: '1553'),
      HotlineNumber(display: '0917-899-8727', dial: '09178998727'),
    ],
  );

  static const inTouch = Hotline(
    id: 'in_touch',
    nameEnglish: 'In Touch Crisis Line',
    nameFilipino: 'In Touch Crisis Line',
    noteEnglish: 'Community crisis support · 24/7, free',
    noteFilipino: 'Suporta sa krisis · 24/7, libre',
    numbers: [
      HotlineNumber(display: '0917-800-1123', dial: '09178001123'),
      HotlineNumber(display: '(02) 8893-7603', dial: '0288937603'),
    ],
  );

  static const all = [emergency, ncmh, inTouch];
}

/// Someone the person trusts and wants one tap away when things are hard.
@immutable
class TrustedContact {
  const TrustedContact({required this.name, required this.phone});

  final String name;
  final String phone;

  /// Digits and a leading plus only, ready for a `tel:` link.
  String get dial {
    final trimmed = phone.trim();
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    return trimmed.startsWith('+') ? '+$digits' : digits;
  }

  bool get isValid =>
      name.trim().isNotEmpty && dial.replaceAll('+', '').length >= 3;

  Map<String, String> toMap() => {'name': name.trim(), 'phone': phone.trim()};

  static TrustedContact? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name'];
    final phone = raw['phone'];
    if (name is! String || phone is! String) return null;
    final contact = TrustedContact(name: name, phone: phone);
    return contact.isValid ? contact : null;
  }

  @override
  bool operator ==(Object other) =>
      other is TrustedContact && other.name == name && other.phone == phone;

  @override
  int get hashCode => Object.hash(name, phone);
}

/// Keeps the trusted contact on this device only, filed under the current
/// identity so a shared phone never shows one person's contact to another.
class TrustedContactStore {
  static const _prefix = 'kaibigan_trusted_contact_v1';

  static String keyFor(String scope) => '${_prefix}_$scope';

  static Future<TrustedContact?> load({String? scope}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyFor(scope ?? OfflineMode.scope));
      if (raw == null || raw.isEmpty) return null;
      return TrustedContact.fromMap(jsonDecode(raw));
    } catch (error) {
      debugPrint('Could not read trusted contact: $error');
      return null;
    }
  }

  static Future<bool> save(TrustedContact contact, {String? scope}) async {
    if (!contact.isValid) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.setString(
      keyFor(scope ?? OfflineMode.scope),
      jsonEncode(contact.toMap()),
    );
  }

  static Future<void> clear({String? scope}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyFor(scope ?? OfflineMode.scope));
  }
}
