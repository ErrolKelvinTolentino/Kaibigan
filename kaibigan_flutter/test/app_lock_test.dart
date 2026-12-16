import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaibigan_flutter/core/services/app_lock_service.dart';
import 'package:kaibigan_flutter/core/theme/app_theme.dart';
import 'package:kaibigan_flutter/features/app_lock/app_lock_gate.dart';
import 'package:kaibigan_flutter/features/app_lock/app_lock_settings_screen.dart';
import 'package:kaibigan_flutter/features/settings/user_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Clock {
  DateTime now = DateTime(2026, 12, 15, 9);
  DateTime call() => now;
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  group('AppLockService', () {
    test('only accepts 4 to 6 digit PINs', () {
      expect(AppLockService.isValidPin('1234'), isTrue);
      expect(AppLockService.isValidPin('123456'), isTrue);
      expect(AppLockService.isValidPin('123'), isFalse);
      expect(AppLockService.isValidPin('1234567'), isFalse);
      expect(AppLockService.isValidPin('12a4'), isFalse);
    });

    test('never stores the PIN itself', () async {
      final lock = AppLockService();
      await lock.load();
      expect(await lock.setPin('2580'), isTrue);

      final raw = await const FlutterSecureStorage()
          .read(key: AppLockService.storageKey);
      expect(raw, isNotNull);
      expect(raw, isNot(contains('2580')));
    });

    test('a saved lock starts locked and opens with the right PIN', () async {
      await AppLockService().setPin('2580');

      final reopened = AppLockService();
      await reopened.load();
      expect(reopened.isEnabled, isTrue);
      expect(reopened.isLocked, isTrue);
      expect(reopened.pinLength, 4);

      expect(await reopened.unlock('0000'), isFalse);
      expect(reopened.isLocked, isTrue);
      expect(await reopened.unlock('2580'), isTrue);
      expect(reopened.isLocked, isFalse);
    });

    test('wrong guesses earn a growing pause', () async {
      final clock = _Clock();
      final lock = AppLockService(clock: clock.call);
      await lock.load();
      await lock.setPin('2580');

      for (var i = 0; i < AppLockService.freeAttempts; i++) {
        await lock.unlock('1111');
      }
      expect(lock.lockoutRemaining, const Duration(seconds: 30));
      // Even the right PIN waits out the pause.
      expect(await lock.unlock('2580'), isFalse);

      clock.now = clock.now.add(const Duration(seconds: 31));
      await lock.unlock('1111');
      expect(lock.lockoutRemaining, const Duration(seconds: 60));

      clock.now = clock.now.add(const Duration(seconds: 61));
      expect(await lock.unlock('2580'), isTrue);
      expect(lock.failedAttempts, 0);
    });

    test('locks again only after being away for the chosen time', () async {
      final clock = _Clock();
      final lock = AppLockService(clock: clock.call);
      await lock.load();
      await lock.setPin('2580');
      await lock.setTimeout(const Duration(minutes: 1));

      lock.markBackgrounded();
      clock.now = clock.now.add(const Duration(seconds: 20));
      lock.markResumed();
      expect(lock.isLocked, isFalse);

      lock.markBackgrounded();
      clock.now = clock.now.add(const Duration(minutes: 2));
      lock.markResumed();
      expect(lock.isLocked, isTrue);
    });

    test('turning it off needs the PIN; reset clears it', () async {
      final lock = AppLockService();
      await lock.load();
      await lock.setPin('2580');

      expect(await lock.disable('0000'), isFalse);
      expect(lock.isEnabled, isTrue);
      expect(await lock.disable('2580'), isTrue);
      expect(lock.isEnabled, isFalse);

      await lock.setPin('123456');
      await lock.reset();
      expect(lock.isEnabled, isFalse);
      expect(
        await const FlutterSecureStorage().read(key: AppLockService.storageKey),
        isNull,
      );
    });

    test('a keystore that never answers does not block the app', () {
      final lock = AppLockService()..giveUpLoading();
      expect(lock.isLoaded, isTrue);
      expect(lock.isLocked, isFalse);
    });
  });

  Future<AppLockService> pumpGate(WidgetTester tester, {String? pin}) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    if (pin != null) await AppLockService().setPin(pin);
    final lock = AppLockService();
    await lock.load();
    final user = UserProvider();
    await user.ready;
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AppLockService>.value(value: lock),
        ChangeNotifierProvider<UserProvider>.value(value: user),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => AppLockGate(child: child!),
        home: const Scaffold(body: Text('My private journal')),
      ),
    ));
    await tester.pumpAndSettle();
    return lock;
  }

  Future<void> typePin(WidgetTester tester, String pin) async {
    for (final digit in pin.split('')) {
      await tester.tap(find.byKey(ValueKey('pin-key-$digit')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('without a lock the app opens straight away', (tester) async {
    await pumpGate(tester);
    expect(find.byKey(const ValueKey('app-lock-screen')), findsNothing);
    expect(find.text('My private journal'), findsOneWidget);
  });

  testWidgets('a locked app hides the journal until the PIN is right',
      (tester) async {
    final lock = await pumpGate(tester, pin: '2580');
    expect(find.byKey(const ValueKey('app-lock-screen')), findsOneWidget);

    await typePin(tester, '1111');
    expect(lock.isLocked, isTrue);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('app-lock-status'))).data,
      contains("didn't match"),
    );

    await typePin(tester, '2580');
    expect(lock.isLocked, isFalse);
    expect(find.byKey(const ValueKey('app-lock-screen')), findsNothing);
    expect(find.text('My private journal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('forgot PIN without an account asks twice before erasing',
      (tester) async {
    final lock = await pumpGate(tester, pin: '2580');
    await tester.tap(find.byKey(const ValueKey('app-lock-forgot')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('app-lock-forgot-panel')), findsOneWidget);
    expect(find.textContaining('cannot be undone'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('app-lock-erase')));
    await tester.pumpAndSettle();
    // Nothing is erased on the first tap.
    expect(lock.isEnabled, isTrue);
    expect(
        find.byKey(const ValueKey('app-lock-erase-confirm')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('app-lock-forgot-back')));
    await tester.pumpAndSettle();
    expect(lock.isEnabled, isTrue);
    expect(find.byKey(const ValueKey('pin-dots')), findsOneWidget);
  });

  testWidgets('setting a PIN needs it typed twice', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final lock = AppLockService();
    await lock.load();
    await tester.pumpWidget(ChangeNotifierProvider<AppLockService>.value(
      value: lock,
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const AppLockSettingsScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('app-lock-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a 4 to 6 digit PIN'), findsOneWidget);

    await typePin(tester, '2580');
    await tester.tap(find.byKey(const ValueKey('pin-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Type it once more'), findsOneWidget);

    await typePin(tester, '9999');
    await tester.pumpAndSettle();
    expect(find.text("Those didn't match. Start again."), findsOneWidget);
    expect(lock.isEnabled, isFalse);

    await typePin(tester, '2580');
    await tester.tap(find.byKey(const ValueKey('pin-submit')));
    await tester.pumpAndSettle();
    await typePin(tester, '2580');
    await tester.pumpAndSettle();

    expect(lock.isEnabled, isTrue);
    expect(find.byKey(const ValueKey('app-lock-change-pin')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
