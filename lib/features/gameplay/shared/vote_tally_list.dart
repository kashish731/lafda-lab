import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../domain/models/prompts.dart';

/// Displays aggregated vote counts with smooth reveal bars, without exposing
/// who cast each individual ballot.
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
    final scheme = Theme.of(context).colorScheme;
    final safeMax = maxPossibleVotes <= 0 ? 1 : maxPossibleVotes;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            for (final (index, entry) in tallies.indexed) ...[
              if (index > 0) const SizedBox(height: AppSpacing.md),
              _TallyRow(
                entry: entry,
                ratio: (entry.votes / safeMax).clamp(0.0, 1.0),
                highlighted: highlightedPlayerIds.contains(entry.player.id),
                barColor: highlightedPlayerIds.contains(entry.player.id)
                    ? scheme.secondary
                    : scheme.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TallyRow extends StatelessWidget {
  const _TallyRow({
    required this.entry,
    required this.ratio,
    required this.highlighted,
    required this.barColor,
  });

  final PlayerVoteTally entry;
  final double ratio;
  final bool highlighted;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final voteLabel = '${entry.votes} vote${entry.votes == 1 ? '' : 's'}';

    return Row(
      children: [
        PlayerAvatar(
          nickname: entry.player.nickname,
          avatarIndex: entry.player.avatarIndex,
          size: 36,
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
                        color: highlighted ? scheme.tertiary : scheme.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    voteLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: highlighted
                          ? scheme.tertiary
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: reducedMotion ? ratio : 0.0, end: ratio),
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    backgroundColor: scheme.surfaceContainerHigh,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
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
