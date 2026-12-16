import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/language_helper.dart';
import '../settings/user_provider.dart';
import 'akbay_safety_sheet.dart';
import 'comfort_corner_screen.dart';

/// Opens Comfort Corner, the app's "I need support now" space.
Future<void> openSupportNow(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const ComfortCornerScreen()),
  );
}

/// A small, calm pill that is always visible at the top of Home.
class NeedSupportButton extends StatelessWidget {
  const NeedSupportButton({super.key, this.compact = false});

  /// Shorter label for narrow phones, so the header never overflows.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final language = context.watch<UserProvider?>()?.language ?? 'english';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = compact
        ? LanguageHelper.pick(language, english: 'Support', filipino: 'Tulong')
        : LanguageHelper.pick(
            language,
            english: 'Need support?',
            filipino: 'Kailangan ng suporta?',
            taglish: 'Need support?',
          );
    return Semantics(
      button: true,
      label: LanguageHelper.pick(
        language,
        english: 'Need support? Open Comfort Corner and crisis hotlines',
        filipino:
            'Kailangan ng suporta? Buksan ang Comfort Corner at mga hotline',
      ),
      excludeSemantics: true,
      child: Material(
        color: isDark
            ? AppColors.softRose.withValues(alpha: 0.18)
            : AppColors.softRose.withValues(alpha: 0.12),
        shape: StadiumBorder(
          side: BorderSide(
            color: AppColors.softRose.withValues(alpha: isDark ? 0.45 : 0.35),
          ),
        ),
        child: InkWell(
          key: const ValueKey('need-support-button'),
          customBorder: const StadiumBorder(),
          onTap: () => openSupportNow(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.favorite_rounded,
                      size: 16, color: AppColors.softRose),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : const Color(0xFF8A3340),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gentle prompt shown after a heavy check-in: a calm space or a real person.
class HeavyMomentSupportCard extends StatelessWidget {
  const HeavyMomentSupportCard({super.key});

  @override
  Widget build(BuildContext context) {
    final language = context.watch<UserProvider?>()?.language ?? 'english';
    String copy(String english, String filipino, [String? taglish]) =>
        LanguageHelper.pick(language,
            english: english, filipino: filipino, taglish: taglish);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      key: const ValueKey('heavy-moment-support-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.softRose.withValues(alpha: isDark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: AppColors.softRose.withValues(alpha: isDark ? 0.4 : 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            copy(
              'This sounds like a heavy moment.',
              'Mukhang mabigat ang sandaling ito.',
              'Mukhang heavy ang moment na ito.',
            ),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isDark
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            copy(
              'Would a slow breath or someone to talk to help right now?',
              'Makakatulong ba ang mabagal na paghinga o isang makakausap ngayon?',
              'Would a slow breath or someone to talk to help ngayon?',
            ),
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const ValueKey('heavy-moment-comfort-corner'),
                onPressed: () => openSupportNow(context),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.honeyGold,
                  foregroundColor: AppColors.onHoney,
                  minimumSize: const Size(48, 44),
                ),
                icon: const Icon(Icons.self_improvement_rounded, size: 18),
                label: Text(copy(
                    'Calm down with me', 'Huminahon tayo', 'Calm down muna')),
              ),
              OutlinedButton.icon(
                key: const ValueKey('heavy-moment-talk'),
                onPressed: () => AkbaySafetySheet.show(context),
                style:
                    OutlinedButton.styleFrom(minimumSize: const Size(48, 44)),
                icon: const Icon(Icons.call_rounded, size: 18),
                label: Text(copy('Talk to someone', 'Makipag-usap sa isang tao',
                    'Talk to someone')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
