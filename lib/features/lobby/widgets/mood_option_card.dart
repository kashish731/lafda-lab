import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/accent_icon_tile.dart';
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
    DareCategory.funny => const Color(0xFF56D4C8),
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
    return _VibeCard(
      label: mood.label,
      description: mood.description,
      icon: mood.icon,
      accent: mood.accent,
      selected: selected,
      onSelected: onSelected,
    );
  }
}

/// Selectable card for picking one of the four [DareCategory] packs, including
/// a clear visual intensity meter so players know what to expect.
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
    return _VibeCard(
      label: category.label,
      description: category.description,
      icon: category.icon,
      accent: category.accent,
      intensityLevel: category.intensityLevel,
      intensityLabel: category.intensityLabel,
      selected: selected,
      onSelected: onSelected,
    );
  }
}

class _VibeCard extends StatelessWidget {
  const _VibeCard({
    required this.label,
    required this.description,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onSelected,
    this.intensityLevel,
    this.intensityLabel,
  });

  final String label;
  final String description;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback onSelected;
  final int? intensityLevel;
  final String? intensityLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: TactilePress(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          decoration: BoxDecoration(
            color: selected
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: selected ? accent : scheme.outline.withValues(alpha: 0.85),
              width: selected ? 2 : 1,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.card),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                AppFeedbackScope.maybeRead(context)?.playSelect();
                onSelected();
              },
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    AccentIconTile(icon: icon, color: accent, size: 42),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  label,
                                  style: theme.textTheme.titleMedium,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (intensityLevel != null &&
                                  intensityLabel != null) ...[
                                const SizedBox(width: AppSpacing.sm),
                                _IntensityPill(
                                  level: intensityLevel!,
                                  label: intensityLabel!,
                                  accent: accent,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            description,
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
    );
  }
}

class _IntensityPill extends StatelessWidget {
  const _IntensityPill({
    required this.level,
    required this.label,
    required this.accent,
  });

  final int level;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 4; i++)
            Padding(
              padding: const EdgeInsets.only(right: 2.5),
              child: Container(
                width: 4.5,
                height: 4.5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= level ? accent : accent.withValues(alpha: 0.25),
                ),
              ),
            ),
          const SizedBox(width: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: accent,
              fontSize: 10,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
