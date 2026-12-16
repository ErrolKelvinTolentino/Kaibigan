import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/services/notification_service.dart';
import '../../core/services/offline_mode.dart';
import '../routines/routine_model.dart';
import 'reminder_planner.dart';
import 'reminder_settings.dart';

/// Where planned reminders go. The real one is [LocalReminderScheduler];
/// tests pass a fake.
abstract class ReminderScheduler {
  /// False on platforms without local notifications (the web build).
  bool get isSupported;
  Future<bool> hasPermission();
  Future<bool> requestPermission();

  /// Replaces every reminder Kaibigan scheduled with [reminders].
  Future<void> replaceAll(List<PlannedReminder> reminders);
}

/// Keeps the phone's scheduled notifications in step with the person's
/// reminder choices and routine times.
class RemindersController extends ChangeNotifier {
  RemindersController({ReminderScheduler? scheduler, ReminderStore? store})
      : _scheduler = scheduler ?? LocalReminderScheduler(),
        _store = store ?? ReminderStore();

  final ReminderScheduler _scheduler;
  final ReminderStore _store;

  ReminderSettings _settings = const ReminderSettings();
  bool _loaded = false;
  bool _disposed = false;
  String? _scope;
  List<RoutineConfig> _routines = const [];
  String _language = 'english';
  String? _lastSignature;
  Future<void> _sync = Future.value();

  ReminderSettings get settings => _settings;
  bool get isLoaded => _loaded;
  bool get isSupported => _scheduler.isSupported;
  List<RoutineConfig> get routines => _routines;

  /// What is scheduled right now (for the settings screen).
  List<PlannedReminder> get plan => ReminderPlanner.plan(
        settings: _settings,
        routines: _routines,
        language: _language,
      );

  /// Called whenever routines or the language change.
  void attach({
    required Iterable<RoutineConfig> routines,
    required String language,
  }) {
    _routines = routines.toList();
    _language = language;
    final scope = OfflineMode.scope;
    if (scope != _scope) {
      _scope = scope;
      _loaded = false;
      unawaited(_load(scope));
      return;
    }
    if (_loaded) _queueSync();
  }

  Future<void> _load(String scope) async {
    final loaded = await _store.load(scope);
    if (_disposed || scope != _scope) return;
    _settings = loaded;
    _loaded = true;
    _lastSignature = null;
    _queueSync();
    notifyListeners();
  }

  Future<bool> hasPermission() => _scheduler.hasPermission();
  Future<bool> requestPermission() => _scheduler.requestPermission();

  Future<void> update(ReminderSettings next) async {
    if (next == _settings) return;
    _settings = next;
    notifyListeners();
    await _store.save(next, _scope);
    _queueSync();
    await _sync;
  }

  /// Waits for any scheduling that is in flight.
  Future<void> flush() => _sync;

  void _queueSync() {
    if (!_scheduler.isSupported) return;
    _sync = _sync.then((_) async {
      final next = plan;
      final signature = next.map((r) => r.signature).join('\n');
      if (signature == _lastSignature) return;
      try {
        await _scheduler.replaceAll(next);
        _lastSignature = signature;
      } catch (error) {
        debugPrint('Reminder scheduling failed: $error');
      }
    });
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
