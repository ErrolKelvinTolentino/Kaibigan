import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaibigan_flutter/core/services/ai_service.dart';
import 'package:kaibigan_flutter/core/theme/app_theme.dart';
import 'package:kaibigan_flutter/features/comfort_corner/akbay_safety_sheet.dart';
import 'package:kaibigan_flutter/features/comfort_corner/comfort_corner_screen.dart';
import 'package:kaibigan_flutter/features/comfort_corner/comfort_provider.dart';
import 'package:kaibigan_flutter/features/comfort_corner/support_contacts.dart';
import 'package:kaibigan_flutter/features/comfort_corner/support_entry.dart';
import 'package:kaibigan_flutter/features/mood_tracking/mood_provider.dart';
import 'package:kaibigan_flutter/features/mood_tracking/mood_tracker_screen.dart';
import 'package:kaibigan_flutter/features/settings/user_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home) => MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => ComfortProvider()),
        ChangeNotifierProvider(create: (_) => MoodProvider()),
      ],
      child: MaterialApp(theme: AppTheme.lightTheme, home: home),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('hotlines', () {
    test('every hotline number matches the AI crisis reply', () {
      for (final language in ['english', 'filipino', 'taglish']) {
        final crisis = AIService.getCrisisResponse('kai', language);
        for (final hotline in SupportHotlines.all) {
          for (final number in hotline.numbers) {
            expect(crisis, contains(number.display),
                reason: '${number.display} missing from $language reply');
          }
        }
      }
    });

    test('NCMH offers a mobile number besides 1553', () {
      final dials = SupportHotlines.ncmh.numbers.map((n) => n.dial);
      expect(dials, containsAll(['1553', '09178998727']));
    });
  });

  group('trusted contact', () {
    test('normalizes the number for dialing and rejects empty input', () {
      expect(
        const TrustedContact(name: 'Ate', phone: '0917 123-4567').dial,
        '09171234567',
      );
      expect(
        const TrustedContact(name: 'Ate', phone: '+63 917 123 4567').dial,
        '+639171234567',
      );
      expect(const TrustedContact(name: ' ', phone: '0917').isValid, isFalse);
      expect(const TrustedContact(name: 'Ate', phone: 'abc').isValid, isFalse);
    });

    test('is stored per identity so a shared phone never mixes them', () async {
      const mine = TrustedContact(name: 'Ate Liza', phone: '09171234567');
      expect(await TrustedContactStore.save(mine, scope: 'user-a'), isTrue);

      expect(await TrustedContactStore.load(scope: 'user-a'), mine);
      expect(await TrustedContactStore.load(scope: 'user-b'), isNull);

      await TrustedContactStore.clear(scope: 'user-a');
      expect(await TrustedContactStore.load(scope: 'user-a'), isNull);
    });
  });

  group('Akbay Safety Net', () {
    testWidgets('shows a call button for every hotline number', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app(const Scaffold(body: AkbaySafetySheet())));
      await tester.pumpAndSettle();

      for (final hotline in SupportHotlines.all) {
        for (final number in hotline.numbers) {
          expect(find.byKey(ValueKey('call-${number.dial}')), findsOneWidget);
        }
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('copies the number when the device cannot place calls',
        (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      // A device that cannot place calls: the launcher reports failure.
      const launcher = MethodChannel('plugins.flutter.io/url_launcher');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        launcher,
        (call) async => false,
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(launcher, null));

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app(const Scaffold(body: AkbaySafetySheet())));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('call-1553')));
      await tester.pumpAndSettle();

      expect(copied, '1553');
      expect(
          find.descendant(
              of: find.byType(SnackBar), matching: find.textContaining('1553')),
          findsOneWidget);
    });

    testWidgets('saves a trusted person and offers to call them',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app(const Scaffold(body: AkbaySafetySheet())));
      await tester.pumpAndSettle();

      await tester
          .ensureVisible(find.byKey(const ValueKey('add-trusted-contact')));
      await tester.tap(find.byKey(const ValueKey('add-trusted-contact')));
      await tester.pumpAndSettle();

      // Saving with nothing filled in explains what is missing.
      await tester.tap(find.byKey(const ValueKey('save-trusted-contact')));
      await tester.pumpAndSettle();
      expect(find.text('Add a name and a phone number.'), findsOneWidget);

      await tester.enterText(
          find.byKey(const ValueKey('trusted-contact-name')), 'Ate Liza');
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('trusted-contact-phone')), '0917 123 4567');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('save-trusted-contact')));
      await tester.pumpAndSettle();

      expect(
          find.byKey(const ValueKey('trusted-contact-card')), findsOneWidget);
      expect(find.text('Ate Liza'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('call-trusted-contact')), findsOneWidget);
      expect(
        await TrustedContactStore.load(),
        const TrustedContact(name: 'Ate Liza', phone: '0917 123 4567'),
      );
    });
  });

  testWidgets('Comfort Corner leads with a way to talk to someone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(const ComfortCornerScreen()));
    await tester.pump(const Duration(milliseconds: 700));

    expect(
        find.byKey(const ValueKey('comfort-talk-to-someone')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('comfort-open-akbay')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const ValueKey('akbay-safety-sheet')), findsOneWidget);
  });

  testWidgets('Need support button opens Comfort Corner', (tester) async {
    await tester.pumpWidget(_app(const Scaffold(
      body: Center(child: NeedSupportButton()),
    )));
    await tester.pumpAndSettle();

    expect(find.text('Need support?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('need-support-button')));
    for (var frame = 0; frame < 4; frame++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.byType(ComfortCornerScreen), findsOneWidget);
  });

  testWidgets('compact Need support button fits a 320px header',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(const Scaffold(
      body: Row(children: [
        Expanded(child: Text('Kaibigan')),
        NeedSupportButton(compact: true),
        SizedBox(width: 52),
      ]),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Support'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Future<void> checkIn(WidgetTester tester, String mood) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(const MoodTrackerScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(mood));
    await tester.pumpAndSettle();
    for (var step = 0; step < 2; step++) {
      final next = find.widgetWithText(ElevatedButton, 'Continue');
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
    }
    final save = find.widgetWithText(ElevatedButton, 'Save check-in');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Check-in saved'), findsOneWidget);
  }

  testWidgets('a Struggling check-in offers calm and a person to talk to',
      (tester) async {
    await checkIn(tester, 'Struggling');
    expect(find.byKey(const ValueKey('heavy-moment-support-card')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a Great check-in does not show the heavy-moment card',
      (tester) async {
    await checkIn(tester, 'Great');
    expect(
        find.byKey(const ValueKey('heavy-moment-support-card')), findsNothing);
  });
}
