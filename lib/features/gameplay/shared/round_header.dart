import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../domain/models/party_mood.dart';
import '../../lobby/widgets/mood_option_card.dart';

/// Game-show stage-light round indicator displaying glowing round bulbs and
/// the current party mood capsule.
class RoundHeader extends StatelessWidget {
  const RoundHeader({
    super.key,
    required this.currentRound,
    required this.totalRounds,
    required this.mood,
  }) : assert(currentRound >= 1),
       assert(totalRounds >= currentRound);

  final int currentRound;
  final int totalRounds;
  final PartyMood mood;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = mood.accent;
    final progress = currentRound / totalRounds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Round $currentRound of $totalRounds',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.warmCream,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      for (var i = 1; i <= totalRounds; i++) ...[
                        if (i > 1) const SizedBox(width: 7),
                        AnimatedContainer(
                          duration: AppMotion.effectiveDuration(
                            context,
                            AppMotion.standard,
                          ),
                          width: i == currentRound ? 26 : 12,
                          height: 10,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            color: i < currentRound
                                ? AppColors.lime
                                : i == currentRound
                                ? AppColors.coral
                                : Colors.white.withValues(alpha: 0.16),
                            boxShadow: i <= currentRound
                                ? [
                                    BoxShadow(
                                      color:
                                          (i < currentRound
                                                  ? AppColors.lime
                                                  : AppColors.coral)
                                              .withValues(alpha: 0.65),
                                      blurRadius: 9,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: accent.withValues(alpha: 0.65)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 4,
                  vertical: 5,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(mood.icon, size: 13.5, color: accent),
                    const SizedBox(width: 5),
                    Text(
                      '${mood.label} vibe',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 3.5,
            backgroundColor: Colors.white.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation<Color>(accent),
          ),
        ),
      ],
    );
  }
}
