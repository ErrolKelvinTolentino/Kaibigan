import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaibigan_flutter/features/home/adaptive_support_recommendation.dart';
import 'package:kaibigan_flutter/features/home/widgets/adaptive_support_card.dart';
import 'package:kaibigan_flutter/features/home/widgets/home_quick_check_in.dart';
import 'package:kaibigan_flutter/features/home/widgets/home_streak_greeting_card.dart';
import 'package:kaibigan_flutter/features/insights/wellness_analytics.dart';
import 'package:kaibigan_flutter/features/mood_tracking/mood_model.dart';
import 'package:kaibigan_flutter/features/mood_tracking/mood_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

MoodLog _moodOnly(int score, DateTime at) => MoodLog(
      id: 'm$score',
      moodScore: score,
      moodLabel: MoodLog.getMoodName(score),
      stressLevel: null,
      energyLevel: null,
      sleepQuality: null,
      anxietyLevel: null,
      createdAt: at,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('mood-only check-ins keep unknowns unknown', () {
    test('a stored row without levels reads back as unknown, not 3', () {
      final log = MoodLog.fromMap({
        'id': 'x',
        'mood_score': 2,
        'mood_label': 'Low',
        'stress_level': null,
        'energy_level': null,
        'sleep_quality': null,
        'anxiety_level': null,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      expect(log.isMoodOnly, isTrue);
      expect(log.stressLevel, isNull);
      expect(log.toMap()['stress_level'], isNull);
    });

    test('suggestions never treat unknown as high stress or low energy', () {
      final now = DateTime.now();
      final okay = AdaptiveSupportEngine.recommend(
        logs: [_moodOnly(3, now.subtract(const Duration(minutes: 5)))],
        now: now,
      );
      expect(okay.reason, AdaptiveSupportReason.balancedPause);

      final low = AdaptiveSupportEngine.recommend(
        logs: [_moodOnly(1, now.subtract(const Duration(minutes: 5)))],
        now: now,
      );
      expect(low.reason, AdaptiveSupportReason.lowMood);
    });

    test('analytics leave stress and energy out for quick check-ins', () {
      final now = DateTime.now();
      final snapshot = WellnessAnalytics.build(
        now: now,
        moods: [_moodOnly(4, now.subtract(const Duration(hours: 1)))],
      );
      expect(snapshot.stress, isNull);
      expect(snapshot.energy, isNull);
    });

    test('one tap saves just the mood on this device', () async {
      SharedPreferences.setMockInitialValues({});
      final provider = MoodProvider(syncOnCreate: false);
      final saved = await provider.logQuickMood(4);
      expect(saved, isNotNull);
      expect(saved!.isMoodOnly, isTrue);

      final reader = MoodProvider(syncOnCreate: false);
      await reader.fetchMoodLogs();
      expect(reader.logs.single.moodScore, 4);
      expect(reader.logs.single.energyLevel, isNull);
    });
  });

  group('days you showed up this week', () {
    test('counts distinct days from Monday to today only', () {
      final wednesday = DateTime(2026, 12, 16, 10);
      final dates = {
        DateTime(2026, 12, 14),
        DateTime(2026, 12, 16),
        DateTime(2026, 12, 13), // last Sunday: a different week
      };
      expect(HomeStreakGreetingCard.daysShownUpThisWeek(dates, wednesday), 2);
      expect(HomeStreakGreetingCard.daysShownUpThisWeek({}, wednesday), 0);
    });

    test('a quiet week reads as fresh, never "0 days"', () {
      expect(HomeStreakGreetingCard.weekPresenceLabel(0, 'english'),
          'A fresh week');
      expect(HomeStreakGreetingCard.weekPresenceLabel(1, 'english'),
          '1 day this week');
      expect(HomeStreakGreetingCard.weekPresenceLabel(3, 'filipino'),
          '3 araw ngayong linggo');
    });
  });

  test('every suggestion explains itself in one line, in both languages', () {
    for (final reason in AdaptiveSupportReason.values) {
      for (final language in ['english', 'filipino']) {
        final line = AdaptiveSupportCard.whyLine(reason, language);
        expect(line, isNotEmpty);
        expect(line.length, lessThan(80), reason: '$reason/$language');
        expect(line, isNot(contains('\n')));
      }
    }
  });

  group('greeting', () {
    testWidgets('asks for a name instead of saying "Friend"', (tester) async {
      var asked = false;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: HomeStreakGreetingCard(
            name: '',
            language: 'english',
            isDark: false,
            activeDates: const {},
            onAskName: () => asked = true,
          ),
        ),
      ));
      expect(find.text('Hi there', findRichText: true), findsOneWidget);
      expect(find.textContaining('Friend'), findsNothing);
      expect(find.text('A fresh week'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('home-ask-name')));
      expect(asked, isTrue);
    });

    testWidgets('one tap on a bee saves without leaving Home', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final provider = MoodProvider(syncOnCreate: false);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: provider,
            builder: (context, _) => HomeQuickCheckIn(
              mood: provider,
              language: 'english',
              isDark: false,
            ),
          ),
        ),
      ));
      expect(find.text('How are you right now?'), findsOneWidget);

      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('home-quick-mood-2')));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();

      expect(provider.logs.single.moodScore, 2);
      expect(provider.logs.single.isMoodOnly, isTrue);
      expect(find.textContaining('Saved: Low'), findsOneWidget);
      // A low check-in brings the gentle support card with it (E1).
      expect(find.byKey(const ValueKey('heavy-moment-support-card')),
          findsOneWidget);
    });
  });
}
