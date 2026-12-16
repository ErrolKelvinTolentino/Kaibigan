import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_lock_service.dart';
import '../../core/utils/language_helper.dart';
import '../settings/user_provider.dart';
import 'pin_pad.dart';

/// Turn the PIN lock on or off, change the PIN, and choose how soon it locks.
class AppLockSettingsScreen extends StatelessWidget {
  const AppLockSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockService>();
    final language = context.watch<UserProvider?>()?.language ?? 'english';
    String copy(String english, String filipino, [String? taglish]) =>
        LanguageHelper.pick(language,
            english: english, filipino: filipino, taglish: taglish);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    String timeoutLabel(Duration timeout) => switch (timeout.inMinutes) {
          0 => copy('Right away', 'Agad'),
          1 => copy('After 1 minute away', 'Pagkalipas ng 1 minuto'),
          final minutes => copy(
              'After $minutes minutes away', 'Pagkalipas ng $minutes minuto'),
        };

    return Scaffold(
      appBar: AppBar(title: Text(copy('App lock', 'Lock ng app'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            copy(
              'Ask for a PIN when Kaibigan opens, so your journal stays '
                  'private on a shared phone. The PIN is kept only on this '
                  'device.',
              'Humingi ng PIN tuwing bubuksan ang Kaibigan, para manatiling '
                  'pribado ang journal mo sa phone na may kahati. Sa device '
                  'lang na ito naka-save ang PIN.',
            ),
            style: TextStyle(fontSize: 14, height: 1.45, color: secondary),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            key: const ValueKey('app-lock-toggle'),
            contentPadding: EdgeInsets.zero,
            title: Text(copy('Lock with a PIN', 'I-lock gamit ang PIN')),
            subtitle: Text(lock.isEnabled
                ? copy('On', 'Naka-on')
                : copy('Off', 'Naka-off')),
            value: lock.isEnabled,
            onChanged: (on) async {
              if (on) {
                await PinSetupFlow.run(context);
              } else {
                await _confirmPinThen(
                    context, copy, (pin) => lock.disable(pin));
              }
            },
          ),
          if (lock.isEnabled) ...[
            const Divider(),
            ListTile(
              key: const ValueKey('app-lock-change-pin'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.pin_outlined),
              title: Text(copy('Change PIN', 'Palitan ang PIN')),
              onTap: () => _confirmPinThen(context, copy, (pin) async {
                final ok = await lock.unlock(pin);
                if (ok && context.mounted) await PinSetupFlow.run(context);
                return ok;
              }),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(
                copy('Lock again', 'I-lock muli'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            for (final choice in AppLockService.timeoutChoices)
              ListTile(
                key: ValueKey('app-lock-timeout-${choice.inMinutes}'),
                contentPadding: EdgeInsets.zero,
                title: Text(timeoutLabel(choice)),
                selected: lock.timeout == choice,
                trailing: lock.timeout == choice
                    ? const Icon(Icons.check_rounded,
                        color: AppColors.sageGreen)
                    : null,
                onTap: () => lock.setTimeout(choice),
              ),
            const SizedBox(height: 12),
            Text(
              copy(
                'Forget the PIN? With an account, sign out and back in to '
                    'reset it. Without an account, resetting erases what '
                    'Kaibigan keeps on this device.',
                'Nakalimutan ang PIN? Kung may account, mag-sign out at '
                    'mag-sign in muli para i-reset. Kung walang account, '
                    'mabubura ang nasa Kaibigan sa device na ito kapag ni-reset.',
              ),
              style: TextStyle(fontSize: 12.5, height: 1.4, color: secondary),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmPinThen(
    BuildContext context,
    String Function(String, String, [String?]) copy,
    Future<bool> Function(String pin) action,
  ) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _PinPromptScreen(
        title: copy('Enter your current PIN', 'Ilagay ang kasalukuyang PIN'),
        wrongText: copy("That PIN didn't match.", 'Hindi tugma ang PIN.'),
        action: action,
      ),
    ));
  }
}

class _PinPromptScreen extends StatefulWidget {
  const _PinPromptScreen({
    required this.title,
    required this.wrongText,
    required this.action,
  });

  final String title;
  final String wrongText;
  final Future<bool> Function(String pin) action;

  @override
  State<_PinPromptScreen> createState() => _PinPromptScreenState();
}

class _PinPromptScreenState extends State<_PinPromptScreen> {
  final _pad = GlobalKey<PinPadState>();
  bool _wrong = false;

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<AppLockService>();
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                _wrong ? widget.wrongText : '',
                style: const TextStyle(color: AppColors.roseStrong),
              ),
              const SizedBox(height: 16),
              PinPad(
                key: _pad,
                autoSubmitLength: lock.pinLength,
                onSubmit: (pin) async {
                  final navigator = Navigator.of(context);
                  final ok = await widget.action(pin);
                  if (!mounted) return;
                  if (ok) {
                    if (navigator.canPop()) navigator.pop();
                  } else {
                    _pad.currentState?.clear();
                    setState(() => _wrong = true);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Choose a PIN, then type it again to confirm.
class PinSetupFlow extends StatefulWidget {
  const PinSetupFlow({super.key});

  static Future<void> run(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PinSetupFlow()),
    );
  }

  @override
  State<PinSetupFlow> createState() => _PinSetupFlowState();
}

class _PinSetupFlowState extends State<PinSetupFlow> {
  String? _first;
  bool _mismatch = false;
  Key _padKey = UniqueKey();

  @override
  Widget build(BuildContext context) {
    final language = context.watch<UserProvider?>()?.language ?? 'english';
    String copy(String english, String filipino) =>
        LanguageHelper.pick(language, english: english, filipino: filipino);
    final confirming = _first != null;

    return Scaffold(
      appBar: AppBar(title: Text(copy('Set a PIN', 'Gumawa ng PIN'))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                confirming
                    ? copy('Type it once more', 'I-type muli')
                    : copy('Choose a 4 to 6 digit PIN',
                        'Pumili ng PIN na 4 hanggang 6 na digit'),
                key: const ValueKey('pin-setup-title'),
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _mismatch
                    ? copy("Those didn't match. Start again.",
                        'Hindi nagtugma. Magsimula muli.')
                    : copy('Avoid birthdays or 1234.',
                        'Iwasan ang birthday o 1234.'),
                style: TextStyle(
                  color: _mismatch ? AppColors.roseStrong : null,
                ),
              ),
              const SizedBox(height: 18),
              PinPad(
                key: _padKey,
                autoSubmitLength: confirming ? _first!.length : null,
                submitLabel: copy('Next', 'Susunod'),
                onSubmit: (pin) async {
                  if (!confirming) {
                    setState(() {
                      _first = pin;
                      _mismatch = false;
                      _padKey = UniqueKey();
                    });
                    return;
                  }
                  if (pin != _first) {
                    setState(() {
                      _first = null;
                      _mismatch = true;
                      _padKey = UniqueKey();
                    });
                    return;
                  }
                  final navigator = Navigator.of(context);
                  await context.read<AppLockService>().setPin(pin);
                  if (mounted && navigator.canPop()) navigator.pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
