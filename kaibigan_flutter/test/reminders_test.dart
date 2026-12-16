import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaibigan_flutter/features/reminders/reminder_planner.dart';
import 'package:kaibigan_flutter/features/reminders/reminder_settings.dart';
import 'package:kaibigan_flutter/features/reminders/reminders_controller.dart';
import 'package:kaibigan_flutter/features/reminders/reminders_screen.dart';
import 'package:kaibigan_flutter/features/routines/routine_model.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeScheduler implements ReminderScheduler {
  _FakeScheduler({
    this.permitted = false,
    this.grant = true,
    this.supported = true,
  });

  final bool supported;
  bool permitted;
  bool grant;
  int permissionRequests = 0;
  final List<List<PlannedReminder>> calls = [];

  @override
  bool get isSupported => supported;

  @override
  Future<bool> hasPermission() async => permitted;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    permitted = grant;
    return grant;
  }

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders) async {
    calls.add(reminders);
  }
}

RoutineConfig _routine(
  String id, {
  TimeOfDay time = const TimeOfDay(hour: 7, minute: 30),
  bool enabled = true,
}) =>
    RoutineConfig(
      id: id,
      title: 'Morning routine',
      subtitle: '',
      type: RoutineType.morning,
      reminderTime: time,
      isEnabled: enabled,
      steps: [
        RoutineStep(
          id: 'step',
          title: 'Breathe',
          subtitle: '',
          icon: Icons.air,
          type: StepType.meditation,
        ),
      ],
      primaryColor: Colors.amber,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ReminderSettings', () {
    test('quiet hours can cross midnight', () {
      const settings = ReminderSettings(
        quietHours: true,
        quietStart: TimeOfDay(hour: 22, minute: 0),
        quietEnd: TimeOfDay(hour: 7, minute: 0),
      );
      expect(settings.isQuiet(const TimeOfDay(hour: 23, minute: 15)), isTrue);
      expect(settings.isQuiet(const TimeOfDay(hour: 6, minute: 59)), isTrue);
      expect(settings.isQuiet(const TimeOfDay(hour: 7, minute: 0)), isFalse);
      expect(settings.isQuiet(const TimeOfDay(hour: 20, minute: 0)), isFalse);
      expect(
        settings
            .copyWith(quietHours: false)
            .isQuiet(const TimeOfDay(hour: 23, minute: 0)),
        isFalse,
      );
    });

    test('survives a save and load, and starts with everything off',
        () async {
      SharedPreferences.setMockInitialValues({});
      final store = ReminderStore();
      expect((await store.load('me')).anyOn, isFalse);
      const settings = ReminderSettings(
        dailyCheckIn: true,
        dailyCheckInTime: TimeOfDay(hour: 21, minute: 5),
        routineIds: {'morning'},
        quietHours: true,
      );
      await store.save(settings, 'me');
      expect(await store.load('me'), settings);
      expect((await store.load('someone-else')).anyOn, isFalse);
    });
  });

  group('ReminderPlanner', () {
    test('nothing is planned until something is turned on', () {
      expect(
        ReminderPlanner.plan(
          settings: const ReminderSettings(),
          routines: [_routine('morning')],
          language: 'english',
        ),
        isEmpty,
      );
    });

    test('plans the check-in and chosen routines at their own times', () {
      final plan = ReminderPlanner.plan(
        settings: const ReminderSettings(
          dailyCheckIn: true,
          routineIds: {'morning', 'night'},
        ),
        routines: [
          _routine('morning'),
          _routine('night', time: const TimeOfDay(hour: 21, minute: 30)),
          _routine('midday', time: const TimeOfDay(hour: 13, minute: 0)),
        ],
        language: 'english',
      );
      expect(plan.map((r) => r.payload),
          ['check-in', 'routine:morning', 'routine:night']);
      expect(plan[1].time, const TimeOfDay(hour: 7, minute: 30));
      expect(plan.map((r) => r.id).toSet(), hasLength(3));
    });

    test('skips turned-off routines and anything inside quiet hours', () {
      final plan = ReminderPlanner.plan(
        settings: const ReminderSettings(
          dailyCheckIn: true,
          dailyCheckInTime: TimeOfDay(hour: 23, minute: 0),
          routineIds: {'morning', 'off'},
          quietHours: true,
        ),
        routines: [_routine('morning'), _routine('off', enabled: false)],
        language: 'english',
      );
      expect(plan.map((r) => r.payload), ['routine:morning']);
    });

    test('ids stay the same for the same routine', () {
      List<int> ids() => ReminderPlanner.plan(
            settings: const ReminderSettings(routineIds: {'custom_1', 'b'}),
            routines: [_routine('custom_1'), _routine('b')],
            language: 'english',
          ).map((r) => r.id).toList();
      expect(ids(), ids());
    });

    test('copy is kind in every language and never guilt-trips', () {
      for (final language in ['english', 'filipino', 'taglish']) {
        final plan = ReminderPlanner.plan(
          settings: const ReminderSettings(
              dailyCheckIn: true, routineIds: {'morning'}),
          routines: [_routine('morning')],
          language: language,
        );
        for (final reminder in plan) {
          final text = '${reminder.title} ${reminder.body}'.toLowerCase();
          expect(text, isNot(contains('streak')));
          expect(text, isNot(contains('missed')));
          expect(text, isNot(contains("don't forget")));
          expect(text, isNot(contains('lumiban')));
          expect(reminder.title, isNotEmpty);
        }
      }
    });
  });

  group('RemindersController', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('schedules on change and skips identical plans', () async {
      final scheduler = _FakeScheduler(permitted: true);
      final controller = RemindersController(scheduler: scheduler);
      controller.attach(routines: [_routine('morning')], language: 'english');
      await pumpEventQueue();
      await controller.flush();
      expect(scheduler.calls, [isEmpty]);

      await controller.update(controller.settings.withRoutine('morning', true));
      expect(scheduler.calls.last.single.payload, 'routine:morning');

      controller.attach(routines: [_routine('morning')], language: 'english');
      await controller.flush();
      expect(scheduler.calls, hasLength(2));

      controller.attach(
        routines: [
          _routine('morning', time: const TimeOfDay(hour: 8, minute: 0)),
        ],
        language: 'english',
      );
      await controller.flush();
      expect(scheduler.calls, hasLength(3));
      expect(scheduler.calls.last.single.time,
          const TimeOfDay(hour: 8, minute: 0));
    });
  });

  group('RemindersScreen', () {
    Future<(RemindersController, _FakeScheduler)> pumpScreen(
      WidgetTester tester, {
      required bool grant,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final scheduler = _FakeScheduler(grant: grant);
      final controller = RemindersController(scheduler: scheduler);
      controller.attach(routines: [_routine('morning')], language: 'english');
      await tester.pumpWidget(
        ChangeNotifierProvider<RemindersController>.value(
          value: controller,
          child: const MaterialApp(home: RemindersScreen()),
        ),
      );
      await tester.pumpAndSettle();
      return (controller, scheduler);
    }

    testWidgets('asks permission with a why, then turns the check-in on',
        (tester) async {
      final (controller, scheduler) = await pumpScreen(tester, grant: true);
      expect(find.text('Morning routine'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('reminder-daily-switch')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reminder-permission-sheet')),
          findsOneWidget);
      expect(find.textContaining('No streak alerts'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('reminder-permission-allow')));
      await tester.pumpAndSettle();
      expect(scheduler.permissionRequests, 1);
      expect(controller.settings.dailyCheckIn, isTrue);
      expect(scheduler.calls.last.single.payload, 'check-in');
    });

    testWidgets('stays off when the person says not now or denies',
        (tester) async {
      final (controller, scheduler) = await pumpScreen(tester, grant: false);

      await tester.tap(find.byKey(const ValueKey('reminder-routine-morning')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reminder-permission-later')));
      await tester.pumpAndSettle();
      expect(scheduler.permissionRequests, 0);
      expect(controller.settings.routineIds, isEmpty);

      await tester.tap(find.byKey(const ValueKey('reminder-routine-morning')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('reminder-permission-allow')));
      await tester.pumpAndSettle();
      expect(scheduler.permissionRequests, 1);
      expect(controller.settings.routineIds, isEmpty);
      expect(find.textContaining('phone’s settings'), findsOneWidget);
    });

    testWidgets('on the web build, says so and keeps switches off',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final scheduler = _FakeScheduler(supported: false);
      final controller = RemindersController(scheduler: scheduler);
      controller.attach(routines: [_routine('morning')], language: 'english');
      await tester.pumpWidget(
        ChangeNotifierProvider<RemindersController>.value(
          value: controller,
          child: const MaterialApp(home: RemindersScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reminders-unsupported')),
          findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reminder-daily-switch')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reminder-permission-sheet')),
          findsNothing);
      expect(controller.settings.dailyCheckIn, isFalse);
      expect(scheduler.calls, isEmpty);
    });
  });
}
