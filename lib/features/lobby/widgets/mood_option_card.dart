import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/models/dare_category.dart';
import '../../../domain/models/party_mood.dart';

/// Presentation visuals for each [PartyMood].
extension PartyMoodVisuals on PartyMood {
  IconData get icon => switch (this) {
    PartyMood.chill => Icons.spa_rounded,
    PartyMood.cheeky => Icons.sentiment_very_satisfied_rounded,
    PartyMood.chaotic => Icons.bolt_rounded,
  };

  Color get accent => switch (this) {
    PartyMood.chill => AppColors.lime,
    PartyMood.cheeky => AppColors.electricPurple,
    PartyMood.chaotic => AppColors.coral,
  };
}

/// Presentation visuals for each [DareCategory].
extension DareCategoryVisuals on DareCategory {
  IconData get icon => switch (this) {
    DareCategory.chill => Icons.spa_rounded,
    DareCategory.funny => Icons.theater_comedy_rounded,
    DareCategory.cheeky => Icons.local_fire_department_rounded,
    DareCategory.chaotic => Icons.bolt_rounded,
  };

  Color get accent => switch (this) {
    DareCategory.chill => AppColors.lime,
    DareCategory.funny => AppColors.arcadeMint,
    DareCategory.cheeky => AppColors.electricPurple,
    DareCategory.chaotic => AppColors.coral,
  };
}

/// Selectable card for picking the party's mood / intensity in the lobby.
class MoodOptionCard extends StatelessWidget {
  const MoodOptionCard({
    super.key,
    required this.mood,
    required this.selected,
    required this.onSelected,
  });

  final PartyMood mood;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = mood.accent;
    final radius = BorderRadius.circular(AppRadius.card + 2);

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: TactilePress(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: AnimatedContainer(
            duration: AppMotion.effectiveDuration(context, AppMotion.fast),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: selected
                    ? [
                        accent.withValues(alpha: 0.28),
                        AppColors.surfacePurpleHigh,
                      ]
                    : [
                        AppColors.surfacePurpleHigh.withValues(alpha: 0.8),
                        AppColors.surfacePurple.withValues(alpha: 0.9),
                      ],
              ),
              border: Border.all(
                color: selected
                    ? accent
                    : AppColors.outlineBright.withValues(alpha: 0.52),
                width: selected ? 2.2 : 1.15,
              ),
              boxShadow: [
                const BoxShadow(
                  color: Color(0xAA090612),
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
                if (selected)
                  BoxShadow(
                    color: accent.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card + 0.5),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    AppFeedbackScope.maybeRead(context)?.playSelect();
                    onSelected();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 5,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: accent.withValues(
                              alpha: selected ? 0.26 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppRadius.button - 2,
                            ),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.65),
                            ),
                          ),
                          child: Icon(mood.icon, color: accent, size: 22),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                mood.label,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: selected
                                      ? AppColors.white
                                      : scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                mood.description,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: selected ? accent : scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact 2×2 arcade equalizer heat tile for picking one of the four
/// [DareCategory] decks in the lobby.
class DareCategoryCard extends StatelessWidget {
  const DareCategoryCard({
    super.key,
    required this.category,
    required this.selected,
    required this.onSelected,
  });

  final DareCategory category;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = category.accent;
    final radius = BorderRadius.circular(AppRadius.card + 2);

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: TactilePress(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: AnimatedContainer(
            duration: AppMotion.effectiveDuration(context, AppMotion.fast),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: selected
                    ? [
                        accent.withValues(alpha: 0.30),
                        AppColors.surfacePurpleHigh,
                      ]
                    : [
                        AppColors.surfacePurpleHigh.withValues(alpha: 0.78),
                        AppColors.surfacePurple.withValues(alpha: 0.92),
                      ],
              ),
              border: Border.all(
                color: selected
                    ? accent
                    : AppColors.outlineBright.withValues(alpha: 0.52),
                width: selected ? 2.2 : 1.15,
              ),
              boxShadow: [
                const BoxShadow(
                  color: Color(0xAA090612),
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
                if (selected)
                  BoxShadow(
                    color: accent.withValues(alpha: 0.32),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card + 0.5),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    AppFeedbackScope.maybeRead(context)?.playSelect();
                    onSelected();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md - 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: accent.withValues(
                                  alpha: selected ? 0.28 : 0.14,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.65),
                                ),
                              ),
                              child: Icon(
                                category.icon,
                                size: 17,
                                color: accent,
                              ),
                            ),
                            const Spacer(),
                            _EqualizerMeter(
                              level: category.intensityLevel,
                              accent: accent,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm + 3),
                        Text(
                          category.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: selected
                                ? AppColors.white
                                : AppColors.warmCream,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          category.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.mutedCream,
                            fontSize: 11.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EqualizerMeter extends StatelessWidget {
  const _EqualizerMeter({required this.level, required this.accent});

  final int level;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 4; i++)
          Container(
            width: 4.5,
            height: 6.0 + i * 3.2,
            margin: const EdgeInsets.only(left: 2.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              color: i <= level
                  ? accent
                  : AppColors.outlineDark.withValues(alpha: 0.8),
              boxShadow: i <= level
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.55),
                        blurRadius: 6,
                      ),
                    ]
                  : null,
            ),
          ),
      ],
    );
  }
}
