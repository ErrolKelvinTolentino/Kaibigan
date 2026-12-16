import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/language_helper.dart';
import '../routines/routine_model.dart';
import '../settings/user_provider.dart';
import 'reminder_settings.dart';
import 'reminders_controller.dart';

String _pick(String language, String english, String filipino,
        [String? taglish]) =>
    LanguageHelper.pick(language,
        english: english, filipino: filipino, taglish: taglish);

/// Asks for notification permission at the moment a reminder is turned on,
/// after a short, honest "why". Returns true when reminders can ring.
Future<bool> ensureReminderPermission(
  BuildContext context,
  RemindersController controller,
) async {
  if (await controller.hasPermission()) return true;
  if (!context.mounted) return false;
  final language = context.read<UserProvider?>()?.language ?? 'english';
  final allow = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        key: const ValueKey('reminder-permission-sheet'),
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.notifications_active_outlined,
                size: 36, color: AppColors.honeyAmber),
            const SizedBox(height: 12),
            Text(
              _pick(language, 'Can Kaibigan send you gentle reminders?',
                  'Puwede bang magpadala ang Kaibigan ng banayad na paalala?'),
              textAlign: TextAlign.center,
              style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              _pick(
                language,
                'Only at the times you pick, only for what you turn on. No streak alerts, ever. You can turn them off anytime.',
                'Sa oras lang na pinili mo, para lang sa binuksan mo. Walang streak alert kailanman. Puwede mo itong patayin anumang oras.',
                'Sa oras lang na pinili mo, para lang sa in-on mo. No streak alerts, ever. Puwede mo itong i-off anytime.',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            FilledButton(
              key: const ValueKey('reminder-permission-allow'),
              onPressed: () => Navigator.pop(sheetContext, true),
              child: Text(
                  _pick(language, 'Allow reminders', 'Payagan ang paalala')),
            ),
            TextButton(
              key: const ValueKey('reminder-permission-later'),
              onPressed: () => Navigator.pop(sheetContext, false),
              child: Text(_pick(language, 'Not now', 'Mamaya na')),
            ),
          ],
        ),
      ),
    ),
  );
  if (allow != true) return false;
  final granted = await controller.requestPermission();
  if (!granted && context.mounted) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
      content: Text(_pick(
        language,
        'Notifications are off for Kaibigan. You can turn them on in your phone’s settings.',
        'Naka-off ang notifications ng Kaibigan. Mabubuksan mo ito sa settings ng phone mo.',
      )),
    ));
  }
  return granted;
}

/// Turns a reminder on (asking permission first) or off.
Future<void> setReminder(
  BuildContext context,
  RemindersController controller,
  ReminderSettings next, {
  required bool turningOn,
}) async {
  if (turningOn && !await ensureReminderPermission(context, controller)) {
    return;
  }
  await controller.update(next);
}

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<RemindersController>();
    final language = context.watch<UserProvider?>()?.language ?? 'english';
    final settings = controller.settings;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    String copy(String english, String filipino, [String? taglish]) =>
        _pick(language, english, filipino, taglish);

    Future<TimeOfDay?> pickTime(TimeOfDay initial) =>
        showTimePicker(context: context, initialTime: initial);

    String quietNote(TimeOfDay time) => settings.isQuiet(time)
        ? copy(' · stays silent (quiet hours)', ' · tahimik (quiet hours)')
        : '';

    final routines = controller.routines
        .where((routine) => routine.activeStepsCount > 0)
        .toList()
      ..sort((a, b) => (a.reminderTime.hour * 60 + a.reminderTime.minute)
          .compareTo(b.reminderTime.hour * 60 + b.reminderTime.minute));

    return Scaffold(
      appBar: AppBar(
        title: Text(copy('Gentle reminders', 'Banayad na paalala')),
      ),
      body: ListView(
        key: const ValueKey('reminders-screen'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (!controller.isSupported)
            Card(
              key: const ValueKey('reminders-unsupported'),
              child: ListTile(
                leading: const Icon(Icons.phone_android_rounded),
                title: Text(copy('Reminders ring on the phone app',
                    'Sa phone app tumutunog ang paalala')),
                subtitle: Text(copy(
                  'This web version can’t send notifications. Open Kaibigan on your Android phone or iPhone to turn reminders on there.',
                  'Hindi makapagpadala ng notification ang web version na ito. Buksan ang Kaibigan sa Android o iPhone para buksan ang paalala roon.',
                )),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
            child: Text(
              copy(
                'Nothing rings unless you turn it on. Kaibigan never sends streak or “you missed a day” alerts.',
                'Walang tutunog hangga’t hindi mo binubuksan. Hindi nagpapadala ang Kaibigan ng streak o “lumiban ka” na alerto.',
                'Walang tutunog unless i-on mo. No streak or “you missed a day” alerts, ever.',
              ),
              style: TextStyle(color: secondary, height: 1.35),
            ),
          ),
          _SectionLabel(copy('Daily check-in', 'Araw-araw na check-in')),
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  key: const ValueKey('reminder-daily-switch'),
                  value: settings.dailyCheckIn,
                  title: Text(copy('Remind me to check in',
                      'Paalalahanan akong mag-check in')),
                  subtitle: Text(copy(
                      'One quiet nudge a day to notice how you feel',
                      'Isang tahimik na paalala para pansinin ang nararamdaman')),
                  onChanged: controller.isSupported
                      ? (on) => setReminder(
                            context,
                            controller,
                            settings.copyWith(dailyCheckIn: on),
                            turningOn: on,
                          )
                      : null,
                ),
                ListTile(
                  key: const ValueKey('reminder-daily-time'),
                  enabled: settings.dailyCheckIn,
                  leading: const Icon(Icons.schedule_rounded),
                  title: Text(copy('Time', 'Oras')),
                  trailing: Text(
                    settings.dailyCheckInTime.format(context) +
                        quietNote(settings.dailyCheckInTime),
                  ),
                  onTap: () async {
                    final time = await pickTime(settings.dailyCheckInTime);
                    if (time != null) {
                      await controller
                          .update(settings.copyWith(dailyCheckInTime: time));
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionLabel(copy('Routines', 'Mga routine')),
          Card(
            child: Column(
              children: [
                if (routines.isEmpty)
                  ListTile(
                    title: Text(copy('No routines yet', 'Wala pang routine')),
                  ),
                for (final routine in routines)
                  _RoutineReminderTile(
                    routine: routine,
                    controller: controller,
                    language: language,
                    quietNote: quietNote(routine.reminderTime),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: Text(
              copy('Change a routine’s time in Routine settings.',
                  'Palitan ang oras ng routine sa Routine settings.'),
              style: TextStyle(color: secondary, fontSize: 12),
            ),
          ),
          const SizedBox(height: 16),
          _SectionLabel(copy('Quiet hours', 'Tahimik na oras')),
          Card(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  key: const ValueKey('reminder-quiet-switch'),
                  value: settings.quietHours,
                  title: Text(copy('Keep reminders silent at night',
                      'Walang paalala sa gabi')),
                  subtitle: Text(copy(
                      'Anything set inside these hours won’t ring',
                      'Hindi tutunog ang anumang nakatakda sa oras na ito')),
                  onChanged: controller.isSupported
                      ? (on) =>
                          controller.update(settings.copyWith(quietHours: on))
                      : null,
                ),
                ListTile(
                  key: const ValueKey('reminder-quiet-start'),
                  enabled: settings.quietHours,
                  leading: const Icon(Icons.bedtime_outlined),
                  title: Text(copy('From', 'Mula')),
                  trailing: Text(settings.quietStart.format(context)),
                  onTap: () async {
                    final time = await pickTime(settings.quietStart);
                    if (time != null) {
                      await controller
                          .update(settings.copyWith(quietStart: time));
                    }
                  },
                ),
                ListTile(
                  key: const ValueKey('reminder-quiet-end'),
                  enabled: settings.quietHours,
                  leading: const Icon(Icons.wb_twilight_rounded),
                  title: Text(copy('Until', 'Hanggang')),
                  trailing: Text(settings.quietEnd.format(context)),
                  onTap: () async {
                    final time = await pickTime(settings.quietEnd);
                    if (time != null) {
                      await controller
                          .update(settings.copyWith(quietEnd: time));
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineReminderTile extends StatelessWidget {
  const _RoutineReminderTile({
    required this.routine,
    required this.controller,
    required this.language,
    required this.quietNote,
  });

  final RoutineConfig routine;
  final RemindersController controller;
  final String language;
  final String quietNote;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final on = settings.routineIds.contains(routine.id);
    return SwitchListTile.adaptive(
      key: ValueKey('reminder-routine-${routine.id}'),
      value: on && routine.isEnabled,
      title: Text(routine.title),
      subtitle: Text(routine.isEnabled
          ? _pick(language, 'At ${routine.reminderTime.format(context)}',
                  'Sa ${routine.reminderTime.format(context)}') +
              quietNote
          : _pick(language, 'This routine is turned off',
              'Naka-off ang routine na ito')),
      onChanged: routine.isEnabled && controller.isSupported
          ? (value) => setReminder(
                context,
                controller,
                settings.withRoutine(routine.id, value),
                turningOn: value,
              )
          : null,
    );
  }
}

/// "Remind me" switch for one routine, used in Routine settings.
class RoutineReminderSwitch extends StatelessWidget {
  const RoutineReminderSwitch({super.key, required this.routine});

  final RoutineConfig routine;

  @override
  Widget build(BuildContext context) {
    final RemindersController controller;
    try {
      controller = context.watch<RemindersController>();
    } catch (_) {
      return const SizedBox.shrink();
    }
    if (!controller.isSupported) return const SizedBox.shrink();
    final language = context.watch<UserProvider?>()?.language ?? 'english';
    final on = controller.settings.routineIds.contains(routine.id);
    return SwitchListTile.adaptive(
      key: ValueKey('routine-remind-${routine.id}'),
      contentPadding: EdgeInsets.zero,
      value: on && routine.isEnabled,
      title: Text(_pick(language, 'Remind me at this time',
          'Paalalahanan ako sa oras na ito')),
      subtitle: Text(_pick(language, 'A gentle nudge, never a guilt trip',
          'Banayad na paalala, hindi paninisi')),
      onChanged: routine.isEnabled
          ? (value) => setReminder(
                context,
                controller,
                controller.settings.withRoutine(routine.id, value),
                turningOn: value,
              )
          : null,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      );
}
