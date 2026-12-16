import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/language_helper.dart';
import '../../comfort_corner/support_entry.dart';
import '../../mood_tracking/mood_model.dart';
import '../../mood_tracking/mood_provider.dart';

/// The five bees at the top of Home. One tap saves a mood-only check-in
/// without leaving Home; stress, energy and sleep stay unknown rather than
/// being filled in with a made-up middle value.
class HomeQuickCheckIn extends StatefulWidget {
  const HomeQuickCheckIn({
    super.key,
    required this.mood,
    required this.language,
    required this.isDark,
    this.onOpenFullCheckIn,
  });

  final MoodProvider? mood;
  final String language;
  final bool isDark;
  final VoidCallback? onOpenFullCheckIn;

  static String moodName(int score, String language) => switch (score) {
        1 => LanguageHelper.pick(language,
            english: 'Struggling', filipino: 'Hirap', taglish: 'Struggling'),
        2 => LanguageHelper.pick(language,
            english: 'Low', filipino: 'Malungkot', taglish: 'Low'),
        3 => LanguageHelper.pick(language,
            english: 'Okay', filipino: 'Ayos lang', taglish: 'Okay lang'),
        4 => LanguageHelper.pick(language,
            english: 'Good', filipino: 'Mabuti', taglish: 'Good'),
        _ => LanguageHelper.pick(language,
            english: 'Great', filipino: 'Masaya', taglish: 'Great'),
      };

  /// Today's most recent check-in, if any.
  static MoodLog? latestToday(Iterable<MoodLog> logs, DateTime now) {
    MoodLog? latest;
    for (final log in logs) {
      final at = log.createdAt.toLocal();
      if (at.year != now.year || at.month != now.month || at.day != now.day) {
        continue;
      }
      if (latest == null || log.createdAt.isAfter(latest.createdAt)) {
        latest = log;
      }
    }
    return latest;
  }

  @override
  State<HomeQuickCheckIn> createState() => _HomeQuickCheckInState();
}

class _HomeQuickCheckInState extends State<HomeQuickCheckIn> {
  int? _saving;

  Future<void> _save(int score) async {
    final mood = widget.mood;
    if (mood == null || _saving != null) return;
    setState(() => _saving = score);
    final saved = await mood.logQuickMood(score);
    if (!mounted) return;
    setState(() => _saving = null);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (saved == null) {
      messenger?.showSnackBar(SnackBar(
        content: Text(LanguageHelper.pick(
          widget.language,
          english: 'That check-in didn’t save. Please try once more.',
          filipino: 'Hindi na-save ang check-in. Pakisubukan muli.',
          taglish: 'Hindi na-save ang check-in. Try ulit please.',
        )),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = widget.language;
    final isDark = widget.isDark;
    final primary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final today = HomeQuickCheckIn.latestToday(
      widget.mood?.logs ?? const [],
      DateTime.now(),
    );

    return Column(
      key: const ValueKey('home-quick-check-in'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(
              today == null
                  ? LanguageHelper.pick(
                      language,
                      english: 'How are you right now?',
                      filipino: 'Kumusta ang pakiramdam mo ngayon?',
                      taglish: 'Kumusta ka right now?',
                    )
                  : LanguageHelper.pick(
                      language,
                      english:
                          'Saved: ${HomeQuickCheckIn.moodName(today.moodScore, language)} · ${DateFormat.jm().format(today.createdAt.toLocal())}',
                      filipino:
                          'Naitala: ${HomeQuickCheckIn.moodName(today.moodScore, language)} · ${DateFormat.jm().format(today.createdAt.toLocal())}',
                    ),
              key: const ValueKey('home-quick-check-in-status'),
              style: TextStyle(
                color: primary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (widget.onOpenFullCheckIn != null)
              TextButton(
                key: const ValueKey('home-quick-check-in-more'),
                onPressed: widget.onOpenFullCheckIn,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor:
                      isDark ? AppColors.honeyGold : AppColors.textPrimaryLight,
                ),
                child: Text(LanguageHelper.pick(
                  language,
                  english: 'More detail',
                  filipino: 'Mas detalyado',
                  taglish: 'More detail',
                )),
              ),
          ],
        ),
        if (today != null)
          Text(
            LanguageHelper.pick(
              language,
              english: 'Tap again any time your mood shifts.',
              filipino: 'Pindutin muli kapag nagbago ang pakiramdam mo.',
              taglish: 'Tap ulit kapag nag-shift ang mood mo.',
            ),
            style: TextStyle(color: secondary, fontSize: 11.5),
          ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var score = 1; score <= 5; score++)
                Expanded(
                  child: _BeeButton(
                    size: (constraints.maxWidth / 5 - 6).clamp(36.0, 50.0),
                    score: score,
                    label: HomeQuickCheckIn.moodName(score, language),
                    selected: today?.moodScore == score,
                    saving: _saving == score,
                    enabled: widget.mood != null && _saving == null,
                    isDark: isDark,
                    onTap: () => _save(score),
                  ),
                ),
            ],
          ),
        ),
        if (today != null && today.moodScore <= 2) ...[
          const SizedBox(height: 12),
          const HeavyMomentSupportCard(),
        ],
      ],
    );
  }
}

class _BeeButton extends StatelessWidget {
  const _BeeButton({
    required this.size,
    required this.score,
    required this.label,
    required this.selected,
    required this.saving,
    required this.enabled,
    required this.isDark,
    required this.onTap,
  });

  final double size;
  final int score;
  final String label;
  final bool selected;
  final bool saving;
  final bool enabled;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = MoodLog.getMoodColor(score);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('home-quick-mood-$score'),
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: size,
                height: size,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? color.withValues(alpha: isDark ? 0.30 : 0.22)
                      : Colors.transparent,
                  border: Border.all(
                    color: selected ? color : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: saving
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Image.asset(
                        MoodLog.getMoodAssetPath(score),
                        cacheWidth: (size * dpr).round(),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            MoodLog.getMoodEmoji(score),
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
