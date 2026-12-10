import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/arcade_surface.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../domain/models/prompts.dart';

/// Arcade scoreboard displaying aggregated vote counts with rank tags and thick
/// animated neon meter bars, without exposing individual voter mappings.
class VoteTallyList extends StatelessWidget {
  const VoteTallyList({
    super.key,
    required this.tallies,
    required this.maxPossibleVotes,
    this.highlightedPlayerIds = const {},
  });

  final List<PlayerVoteTally> tallies;
  final int maxPossibleVotes;
  final Set<String> highlightedPlayerIds;

  @override
  Widget build(BuildContext context) {
    final safeMax = maxPossibleVotes <= 0 ? 1 : maxPossibleVotes;

    return ArcadeSurface(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          for (final (index, entry) in tallies.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.md),
            _TallyRow(
              rank: index + 1,
              entry: entry,
              ratio: (entry.votes / safeMax).clamp(0.0, 1.0),
              highlighted: highlightedPlayerIds.contains(entry.player.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _TallyRow extends StatelessWidget {
  const _TallyRow({
    required this.rank,
    required this.entry,
    required this.ratio,
    required this.highlighted,
  });

  final int rank;
  final PlayerVoteTally entry;
  final double ratio;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final voteLabel = '${entry.votes} vote${entry.votes == 1 ? '' : 's'}';

    return Row(
      children: [
        SizedBox(
          width: 24,
          child: Text(
            '#$rank',
            style: theme.textTheme.labelSmall?.copyWith(
              color: highlighted ? AppColors.lime : scheme.onSurfaceVariant,
              fontFeatures: AppTextStyles.tabularFigures,
            ),
          ),
        ),
        PlayerAvatar(
          nickname: entry.player.nickname,
          avatarIndex: entry.player.avatarIndex,
          size: 38,
          highlighted: highlighted,
        ),
        const SizedBox(width: AppSpacing.sm + 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.player.nickname,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: highlighted ? AppColors.lime : scheme.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: highlighted
                          ? AppColors.lime.withValues(alpha: 0.2)
                          : AppColors.obsidian.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: highlighted
                            ? AppColors.lime.withValues(alpha: 0.72)
                            : Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Text(
                      voteLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: highlighted
                            ? AppColors.lime
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                        fontFeatures: AppTextStyles.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: Container(
                  height: 11,
                  color: AppColors.obsidian.withValues(alpha: 0.72),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('tally-${entry.player.id}-${entry.votes}'),
                    tween: Tween(
                      begin: reducedMotion ? ratio : 0.0,
                      end: ratio,
                    ),
                    duration: AppMotion.effectiveDuration(
                      context,
                      const Duration(milliseconds: 360),
                    ),
                    curve: AppMotion.standardCurve,
                    builder: (context, value, _) {
                      if (value <= 0) return const SizedBox.shrink();
                      return FractionallySizedBox(
                        widthFactor: value,
                        alignment: Alignment.centerLeft,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            gradient: LinearGradient(
                              colors: highlighted
                                  ? const [AppColors.coral, AppColors.lime]
                                  : const [
                                      AppColors.electricPurple,
                                      AppColors.flaskMagenta,
                                    ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
