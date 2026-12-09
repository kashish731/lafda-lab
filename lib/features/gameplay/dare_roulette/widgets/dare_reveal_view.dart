import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/prompts.dart';
import '../../../lobby/widgets/mood_option_card.dart';

/// Dramatic dare reveal presentation ("YOUR FATE HAS BEEN SEALED.").
class DareRevealView extends StatelessWidget {
  const DareRevealView({
    super.key,
    required this.player,
    required this.dare,
    required this.canReroll,
  });

  final Player player;
  final DarePrompt dare;
  final bool canReroll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = dare.category.accent;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      key: ValueKey('reveal-${dare.id}'),
      tween: Tween(begin: reducedMotion ? 1.0 : 0.94, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Player identity header.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  PlayerAvatar(
                    nickname: player.nickname,
                    avatarIndex: player.avatarIndex,
                    size: 48,
                    highlighted: true,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'YOUR FATE HAS BEEN SEALED.',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.lime,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "${player.nickname}'s challenge",
                          style: theme.textTheme.titleLarge,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Focal dare card.
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: accent.withValues(alpha: 0.75),
                width: 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.14),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 2,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(dare.category.icon, size: 15, color: accent),
                          const SizedBox(width: 6),
                          Text(
                            dare.category.label.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (dare.hasTimer)
                      Container(
                        key: const Key('dare-duration-badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.midnightDeep.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: AppColors.lime.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              size: 14,
                              color: AppColors.lime,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${dare.durationSeconds}s timed',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.lime,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  dare.text,
                  key: const Key('revealed-dare-text'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    height: 1.32,
                    fontSize: 23,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  canReroll
                      ? 'Accept it, use your 1 reroll, or skip with zero drama.'
                      : 'Reroll used for this turn. Accept it or skip with zero drama.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
