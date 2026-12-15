import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_lock_service.dart';
import '../../core/utils/language_helper.dart';
import '../../core/widgets/kaibigan_logo.dart';
import '../settings/user_provider.dart';
import 'pin_pad.dart';

/// Covers the whole app with the PIN screen while the lock is engaged, and
/// engages it again when the app has been away longer than the chosen time.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = context.read<AppLockService?>();
    if (lock == null) return;
    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        lock.markBackgrounded();
      case AppLifecycleState.resumed:
        lock.markResumed();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockService?>();
    if (lock == null) return widget.child;
    // Until the saved lock is read, show nothing private.
    final covered = !lock.isLoaded || lock.isLocked;
    return Stack(
      children: [
        // Keep the app alive underneath so unlocking returns to the same
        // place, but hide it from screen readers and taps while locked.
        ExcludeSemantics(
          excluding: covered,
          child: IgnorePointer(ignoring: covered, child: widget.child),
        ),
        if (covered)
          Positioned.fill(
            child: lock.isLoaded
                ? const AppLockScreen()
                : const ColoredBox(color: AppColors.warmCream),
          ),
      ],
    );
  }
}

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final _pad = GlobalKey<PinPadState>();
  bool _wrong = false;
  bool _forgot = false;
  bool _confirmErase = false;
  bool _working = false;
  Timer? _ticker;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      final left = context.read<AppLockService>().lockoutRemaining;
      setState(() {});
      if (left == Duration.zero) timer.cancel();
    });
  }

  Future<void> _tryPin(String pin) async {
    final lock = context.read<AppLockService>();
    final ok = await lock.unlock(pin);
    if (!mounted) return;
    if (ok) return;
    _pad.currentState?.clear();
    setState(() => _wrong = true);
    if (lock.lockoutRemaining > Duration.zero) _startTicker();
  }

  Future<void> _signOutAndReset() async {
    setState(() => _working = true);
    final user = context.read<UserProvider>();
    final lock = context.read<AppLockService>();
    await user.logout();
    if (user.isAuthenticated) {
      // Sign-out failed (offline?). Keep the lock; say why.
      if (mounted) setState(() => _working = false);
      return;
    }
    await lock.reset();
  }

  Future<void> _eraseAndReset() async {
    setState(() => _working = true);
    final user = context.read<UserProvider>();
    final lock = context.read<AppLockService>();
    await user.eraseThisDevice();
    await lock.reset();
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockService>();
    final user = context.watch<UserProvider?>();
    final language = user?.language ?? 'english';
    String copy(String english, String filipino, [String? taglish]) =>
        LanguageHelper.pick(language,
            english: english, filipino: filipino, taglish: taglish);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final waiting = lock.lockoutRemaining;

    final String status;
    if (waiting > Duration.zero) {
      status = copy(
        'Too many tries. Try again in ${waiting.inSeconds + 1}s.',
        'Masyadong maraming subok. Subukan muli sa ${waiting.inSeconds + 1}s.',
      );
    } else if (_wrong) {
      status = copy("That PIN didn't match. Try again.",
          'Hindi tugma ang PIN. Subukan muli.');
    } else {
      status = copy(
          'Enter your PIN to open Kaibigan.',
          'Ilagay ang PIN para buksan ang Kaibigan.',
          'I-enter ang PIN para buksan ang Kaibigan.');
    }

    return Material(
      key: const ValueKey('app-lock-screen'),
      color: isDark ? AppColors.darkBackground : AppColors.warmCream,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _forgot
                  ? _buildForgot(copy, secondary, user)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const KaibiganLogo(size: 56),
                        const SizedBox(height: 14),
                        Text(
                          copy('Welcome back', 'Maligayang pagbabalik',
                              'Welcome back'),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            status,
                            key: const ValueKey('app-lock-status'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: _wrong || waiting > Duration.zero
                                  ? AppColors.roseStrong
                                  : secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 26),
                        PinPad(
                          key: _pad,
                          autoSubmitLength: lock.pinLength,
                          enabled: waiting == Duration.zero,
                          deleteLabel: copy('Delete', 'Burahin'),
                          onSubmit: _tryPin,
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          key: const ValueKey('app-lock-forgot'),
                          onPressed: () => setState(() => _forgot = true),
                          child:
                              Text(copy('Forgot PIN?', 'Nakalimutan ang PIN?')),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForgot(
    String Function(String, String, [String?]) copy,
    Color secondary,
    UserProvider? user,
  ) {
    final hasAccount = user?.isAuthenticated ?? false;
    return Column(
      key: const ValueKey('app-lock-forgot-panel'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          copy('Forgot your PIN?', 'Nakalimutan ang PIN?'),
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Text(
          hasAccount
              ? copy(
                  'Sign out, then sign back in with your password. Your '
                      'entries are saved to your account, and the lock is '
                      'removed so you can set a new PIN.',
                  'Mag-sign out, saka mag-sign in muli gamit ang password mo. '
                      'Naka-save sa account mo ang mga tala mo, at aalisin ang '
                      'lock para makagawa ka ng bagong PIN.',
                )
              : copy(
                  'You use Kaibigan without an account, so there is no '
                      'password to prove it is you. The only way to remove '
                      'the lock is to erase everything Kaibigan keeps on this '
                      'device. This cannot be undone.',
                  'Ginagamit mo ang Kaibigan nang walang account, kaya walang '
                      'password na magpapatunay na ikaw ito. Ang tanging paraan '
                      'para alisin ang lock ay burahin ang lahat ng nasa '
                      'Kaibigan sa device na ito. Hindi na ito maibabalik.',
                ),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, height: 1.45, color: secondary),
        ),
        const SizedBox(height: 22),
        if (hasAccount)
          FilledButton(
            key: const ValueKey('app-lock-sign-out-reset'),
            onPressed: _working ? null : _signOutAndReset,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.honeyGold,
              foregroundColor: AppColors.onHoney,
              minimumSize: const Size(48, 50),
            ),
            child: Text(copy('Sign out and reset the lock',
                'Mag-sign out at i-reset ang lock')),
          )
        else if (!_confirmErase)
          OutlinedButton(
            key: const ValueKey('app-lock-erase'),
            onPressed:
                _working ? null : () => setState(() => _confirmErase = true),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.roseStrong,
              minimumSize: const Size(48, 50),
            ),
            child: Text(copy('Erase this device\'s Kaibigan data',
                'Burahin ang data ng Kaibigan sa device na ito')),
          )
        else
          FilledButton(
            key: const ValueKey('app-lock-erase-confirm'),
            onPressed: _working ? null : _eraseAndReset,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.roseStrong,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 50),
            ),
            child: Text(copy('Yes, erase everything and unlock',
                'Oo, burahin lahat at i-unlock')),
          ),
        if (hasAccount && (user?.authError != null))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              user!.authError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.roseStrong),
            ),
          ),
        const SizedBox(height: 8),
        TextButton(
          key: const ValueKey('app-lock-forgot-back'),
          onPressed: () => setState(() {
            _forgot = false;
            _confirmErase = false;
          }),
          child: Text(copy('Back to PIN', 'Bumalik sa PIN')),
        ),
      ],
    );
  }
}
