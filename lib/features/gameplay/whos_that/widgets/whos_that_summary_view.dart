import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/models/whos_that_models.dart';
import '../../shared/vote_tally_list.dart';

/// Engaging five-round summary backed strictly by actual voting results.
class WhosThatSummaryView extends StatelessWidget {
  const WhosThatSummaryView({
    super.key,
    required this.summary,
    required this.playerCount,
  });

  final WhosThatGameSummary summary;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final topVotes = summary.standings.isEmpty
        ? 0
        : summary.standings.first.votes;
    final topIds = topVotes == 0
        ? const <String>{}
        : summary.standings
              .where((t) => t.votes == topVotes)
              .map((t) => t.player.id)
              .toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Closing header card.
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: AppColors.electricPurple.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "THAT'S A WRAP",
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.lime,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${summary.completedRounds} rounds · ${summary.totalVotesCast} secret votes',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  if (summary.unanimousRounds > 0)
                    _StatPill(
                      label:
                          '${summary.unanimousRounds} unanimous sweep${summary.unanimousRounds == 1 ? '' : 's'}',
                      accent: AppColors.coral,
                    ),
                  if (summary.tiedRounds > 0)
                    _StatPill(
                      label:
                          '${summary.tiedRounds} split tie${summary.tiedRounds == 1 ? '' : 's'}',
                      accent: AppColors.lime,
                    ),
                ],
              ),
            ],
          ),
        ),

        // Data-backed playful awards.
        if (summary.awards.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('Night awards', style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.sm + 4),
          for (final award in summary.awards)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
              child: _AwardCard(award: award),
            ),
        ],

        // Lifetime vote standings.
        const SizedBox(height: AppSpacing.md),
        Text('Total votes received', style: theme.textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.sm + 4),
        VoteTallyList(
          tallies: summary.standings,
          maxPossibleVotes: playerCount * summary.completedRounds,
          highlightedPlayerIds: topIds,
        ),

        // Round-by-round highlights.
        if (summary.history.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text('Round highlights', style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.sm + 4),
          for (final round in summary.history)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _RoundHighlightCard(round: round),
            ),
        ],
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: accent,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _AwardCard extends StatelessWidget {
  const _AwardCard({required this.award});

  final WhosThatAward award;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            if (award.recipients.isNotEmpty)
              PlayerAvatar(
                nickname: award.recipients.first.nickname,
                avatarIndex: award.recipients.first.avatarIndex,
                size: 44,
                highlighted: true,
              ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    award.title.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.lime,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    award.recipientNames,
                    style: theme.textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    award.subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundHighlightCard extends StatelessWidget {
  const _RoundHighlightCard({required this.round});

  final WhosThatRoundResult round;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final winnerLabel = round.winners.map((p) => p.nickname).join(' & ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'ROUND ${round.roundNumber}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                if (round.reaction != null)
                  Text(
                    round.reaction!.displayLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.lime,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(round.prompt.text, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.xs + 2),
            Text(
              round.isTie ? 'Tied: $winnerLabel' : 'Picked: $winnerLabel',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.lime,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
