import 'package:flutter/material.dart';

import '../../core/utils/language_helper.dart';
import '../routines/routine_model.dart';
import 'reminder_settings.dart';

/// One daily notification, ready to hand to the scheduler.
@immutable
class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.time,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final TimeOfDay time;
  final String title;
  final String body;

  /// `check-in` or `routine:<id>`; tells the app what was tapped.
  final String payload;

  String get signature =>
      '$id@${time.hour}:${time.minute}|$title|$body|$payload';
}

/// Turns settings + routines into the exact list of daily reminders.
/// Pure and synchronous so it can be tested without a device.
class ReminderPlanner {
  static const checkInId = 7000;
  static const _routineBase = 7100;
  static const _routineRange = 800;

  static List<PlannedReminder> plan({
    required ReminderSettings settings,
    required Iterable<RoutineConfig> routines,
    required String language,
  }) {
    String pick(String english, String filipino, [String? taglish]) =>
        LanguageHelper.pick(language,
            english: english, filipino: filipino, taglish: taglish);

    final out = <PlannedReminder>[];
    if (settings.dailyCheckIn && !settings.isQuiet(settings.dailyCheckInTime)) {
      out.add(PlannedReminder(
        id: checkInId,
        time: settings.dailyCheckInTime,
        title: pick('A small pause is here', 'May maliit na pahinga rito',
            'A small pause is here'),
        body: pick(
          'If you want, tell Kai how today feels. No pressure.',
          'Kung gusto mo, ikuwento kay Kai ang araw mo. Walang pressure.',
          'If you want, i-share kay Kai kung kumusta ang araw mo. No pressure.',
        ),
        payload: 'check-in',
      ));
    }

    final used = <int>{checkInId};
    final sorted = routines.toList()..sort((a, b) => a.id.compareTo(b.id));
    for (final routine in sorted) {
      if (!settings.routineIds.contains(routine.id) ||
          !routine.isEnabled ||
          routine.activeStepsCount == 0 ||
          settings.isQuiet(routine.reminderTime)) {
        continue;
      }
      var id = _routineBase + _stableHash(routine.id) % _routineRange;
      while (used.contains(id)) {
        id = _routineBase + (id - _routineBase + 1) % _routineRange;
      }
      used.add(id);
      out.add(PlannedReminder(
        id: id,
        time: routine.reminderTime,
        title: pick(
          '${routine.title} is here when you are ready',
          'Narito ang ${routine.title} kapag handa ka na',
          '${routine.title} is here when you’re ready',
        ),
        body: pick(
          'A small pause is here if you want it. Skipping is okay too.',
          'May maliit na pahinga kung gusto mo. Ayos lang din lumaktaw.',
          'A small pause is here if you want it. Okay lang din mag-skip.',
        ),
        payload: 'routine:${routine.id}',
      ));
    }
    return out;
  }

  // FNV-1a: the same routine id always gets the same notification id.
  static int _stableHash(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash;
  }
}
