import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/games/impostor_engine.dart';
import '../../../../domain/models/impostor_models.dart';
import '../../shared/vote_tally_list.dart';
import 'clue_round_view.dart';

/// Mystery-closing recap screen showing the outcome, secret word, impostor
/// identity, aggregated vote tally, clue history, and strictly data-backed
/// awards.
class ImpostorRecapView extends StatelessWidget {
  const ImpostorRecapView({
    super.key,
    required this.outcome,
    required this.record,
    required this.playerCount,
  });

  final ImpostorOutcome outcome;
  final ImpostorRoundRecord record;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final impostor = record.impostor;

    final (eyebrow, headline, subhead, accent) = switch (outcome) {
      ImpostorOutcome.crewCaughtImpostor => (
        'CASE CLOSED · CREW WINS',
        'Crew wins!',
        record.guessedWord == null
            ? '${impostor.nickname} was caught and passed on the final guess.'
            : '${impostor.nickname} was caught and guessed '
                  '"${record.guessedWord}".',
        AppColors.lime,
      ),
      ImpostorOutcome.impostorGuessedWord => (
        'PLOT TWIST · IMPOSTOR WINS',
        '${impostor.nickname} stole the win!',
        'Caught in the vote, then nailed "${record.secretWord}" under pressure.',
        AppColors.coral,
      ),
      ImpostorOutcome.impostorEscaped => (
        'CASE UNSOLVED · IMPOSTOR WINS',
        record.wasTieVote
            ? 'Split vote — ${impostor.nickname} escapes!'
            : '${impostor.nickname} slipped away!',
        record.wasTieVote
            ? 'The room deadlocked and let The Impostor walk.'
            : 'The room voted for the wrong suspect.',
        AppColors.coral,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Outcome & dossier card.
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: accent.withValues(alpha: 0.78),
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
              Text(
                eyebrow,
                style: theme.textTheme.labelSmall?.copyWith(color: accent),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                headline,
                key: const Key('impostor-outcome-headline'),
                style: theme.textTheme.headlineSmall?.copyWith(color: accent),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subhead,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  PlayerAvatar(
                    nickname: impostor.nickname,
                    avatarIndex: impostor.avatarIndex,
                    size: 46,
                    highlighted: true,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'THE IMPOSTOR',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.coral,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          impostor.nickname,
                          style: theme.textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppRadius.button),
                  border: Border.all(
                    color: scheme.outline.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SECRET WORD · ${record.category.toUpperCase()}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.lime,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '⚡ ${record.secretWord}',
                      key: const Key('recap-secret-word'),
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Impostor hint: ${record.impostorHint}',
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

        // Data-backed round awards (only rendered when supported by real data).
        if (record.awards.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'ROUND AWARDS',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final award in record.awards)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _AwardCard(award: award),
            ),
        ],

        const SizedBox(height: AppSpacing.md),
        VoteTallyList(
          tallies: record.tallies,
          maxPossibleVotes: playerCount,
          highlightedPlayerIds: {impostor.id},
        ),

        if (record.clueTurns.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ClueHistoryCard(turns: record.clueTurns),
        ],
      ],
    );
  }
}

class _AwardCard extends StatelessWidget {
  const _AwardCard({required this.award});

  final ImpostorAward award;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final names = award.recipients.map((p) => p.nickname).join(', ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.electricPurple.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.lime,
                size: 20,
              ),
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
                  Text(names, style: theme.textTheme.titleMedium),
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
