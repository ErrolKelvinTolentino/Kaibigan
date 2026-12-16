import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/offline_mode.dart';

/// What the person asked to be reminded about. Everything starts off: a
/// reminder only exists after someone turns it on.
@immutable
class ReminderSettings {
  const ReminderSettings({
    this.dailyCheckIn = false,
    this.dailyCheckInTime = const TimeOfDay(hour: 20, minute: 0),
    this.routineIds = const {},
    this.quietHours = false,
    this.quietStart = const TimeOfDay(hour: 22, minute: 0),
    this.quietEnd = const TimeOfDay(hour: 7, minute: 0),
  });

  final bool dailyCheckIn;
  final TimeOfDay dailyCheckInTime;

  /// Routines whose own time should ring.
  final Set<String> routineIds;
  final bool quietHours;
  final TimeOfDay quietStart;
  final TimeOfDay quietEnd;

  bool get anyOn => dailyCheckIn || routineIds.isNotEmpty;

  /// True when [time] falls inside quiet hours (which may cross midnight).
  bool isQuiet(TimeOfDay time) {
    if (!quietHours) return false;
    final t = time.hour * 60 + time.minute;
    final start = quietStart.hour * 60 + quietStart.minute;
    final end = quietEnd.hour * 60 + quietEnd.minute;
    if (start == end) return false;
    return start < end ? t >= start && t < end : t >= start || t < end;
  }

  ReminderSettings copyWith({
    bool? dailyCheckIn,
    TimeOfDay? dailyCheckInTime,
    Set<String>? routineIds,
    bool? quietHours,
    TimeOfDay? quietStart,
    TimeOfDay? quietEnd,
  }) =>
      ReminderSettings(
        dailyCheckIn: dailyCheckIn ?? this.dailyCheckIn,
        dailyCheckInTime: dailyCheckInTime ?? this.dailyCheckInTime,
        routineIds: routineIds ?? this.routineIds,
        quietHours: quietHours ?? this.quietHours,
        quietStart: quietStart ?? this.quietStart,
        quietEnd: quietEnd ?? this.quietEnd,
      );

  ReminderSettings withRoutine(String id, bool on) => copyWith(
        routineIds: on ? {...routineIds, id} : ({...routineIds}..remove(id)),
      );

  Map<String, dynamic> toJson() => {
        'dailyCheckIn': dailyCheckIn,
        'dailyCheckInTime': _time(dailyCheckInTime),
        'routineIds': routineIds.toList()..sort(),
        'quietHours': quietHours,
        'quietStart': _time(quietStart),
        'quietEnd': _time(quietEnd),
      };

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    const defaults = ReminderSettings();
    return ReminderSettings(
      dailyCheckIn: json['dailyCheckIn'] == true,
      dailyCheckInTime:
          _parse(json['dailyCheckInTime']) ?? defaults.dailyCheckInTime,
      routineIds: {
        for (final id in json['routineIds'] as List<dynamic>? ?? const [])
          if (id is String && id.isNotEmpty) id,
      },
      quietHours: json['quietHours'] == true,
      quietStart: _parse(json['quietStart']) ?? defaults.quietStart,
      quietEnd: _parse(json['quietEnd']) ?? defaults.quietEnd,
    );
  }

  static String _time(TimeOfDay t) => '${t.hour}:${t.minute}';

  static TimeOfDay? _parse(Object? raw) {
    if (raw is! String) return null;
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return TimeOfDay(hour: h, minute: m);
  }

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

/// Saves reminder choices per person on this device (same scope as the rest
/// of the on-device data).
class ReminderStore {
  static String keyFor(String scope) => 'kaibigan_reminders_v1_$scope';

  Future<ReminderSettings> load([String? scope]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(keyFor(scope ?? OfflineMode.scope));
      if (raw == null) return const ReminderSettings();
      return ReminderSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ReminderSettings();
    }
  }

  Future<void> save(ReminderSettings settings, [String? scope]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      keyFor(scope ?? OfflineMode.scope),
      jsonEncode(settings.toJson()),
    );
  }
}
