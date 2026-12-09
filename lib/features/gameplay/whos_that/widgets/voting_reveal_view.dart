import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/whos_that_models.dart';
import '../../shared/vote_tally_list.dart';

/// Dramatic result reveal showing aggregated votes (never individual ballots),
/// optional defence trigger, and lightweight group reactions.
class VotingRevealView extends StatelessWidget {
  const VotingRevealView({
    super.key,
    required this.result,
    required this.playerCount,
    required this.canStartDefense,
    required this.onStartDefense,
    required this.onSelectReaction,
  });

  final WhosThatRoundResult result;
  final int playerCount;
  final bool canStartDefense;
  final VoidCallback onStartDefense;
  final ValueChanged<WhosThatReaction> onSelectReaction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final winnerNames = result.winners.map((p) => p.nickname).join(' & ');
    final winnerIds = result.winners.map((p) => p.id).toSet();
    final headline = result.isTie
        ? "IT'S A TIE: ${winnerNames.toUpperCase()}!"
        : "IT'S ${winnerNames.toUpperCase()}!";
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      key: ValueKey('wt-reveal-anim-${result.roundNumber}'),
      tween: Tween(begin: reducedMotion ? 1.0 : 0.93, end: 1.0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Winner announcement card.
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: AppColors.lime.withValues(alpha: 0.78),
                width: 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.lime.withValues(alpha: 0.14),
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
                    Text(
                      'THE GROUP HAS SPOKEN...',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.lime,
                      ),
                    ),
                    if (result.isUnanimous)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.coral.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          'UNANIMOUS',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.coral,
                            fontSize: 10,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (result.winners.isNotEmpty) ...[
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final winner in result.winners)
                        PlayerAvatar(
                          nickname: winner.nickname,
                          avatarIndex: winner.avatarIndex,
                          size: 52,
                          highlighted: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(
                  headline,
                  key: const Key('whos-that-reveal-headline'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.lime,
                    fontSize: 24,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(result.prompt.text, style: theme.textTheme.bodyLarge),
                if (result.reaction != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    key: const Key('selected-reaction-badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 4,
                      vertical: AppSpacing.xs + 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.electricPurple.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: AppColors.electricPurple.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Text(
                      result.reaction!.displayLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.warmCream,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Aggregated vote tally (anonymous totals only).
          VoteTallyList(
            tallies: result.tallies,
            maxPossibleVotes: playerCount,
            highlightedPlayerIds: winnerIds,
          ),
          const SizedBox(height: AppSpacing.md),

          // Optional Defend Yourself card.
          if (canStartDefense) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$winnerNames, care to explain yourself? 😂',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Totally optional — grab 15 seconds to plead your case or skip straight ahead.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm + 4),
                    TactilePress(
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const Key('defend-yourself-button'),
                          onPressed: () {
                            AppFeedbackScope.maybeRead(context)?.playSelect();
                            onStartDefense();
                          },
                          icon: const Icon(
                            Icons.record_voice_over_rounded,
                            size: 18,
                          ),
                          label: const Text('DEFEND YOURSELF'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Lightweight optional group reactions.
          WhosThatReactionStrip(
            selectedReaction: result.reaction,
            onSelectReaction: onSelectReaction,
          ),
        ],
      ),
    );
  }
}

/// Optional one-tap group reaction bar (locked once chosen for the round).
class WhosThatReactionStrip extends StatelessWidget {
  const WhosThatReactionStrip({
    super.key,
    required this.selectedReaction,
    required this.onSelectReaction,
  });

  final WhosThatReaction? selectedReaction;
  final ValueChanged<WhosThatReaction> onSelectReaction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              selectedReaction == null
                  ? 'GROUP REACTION (OPTIONAL)'
                  : 'GROUP REACTION LOCKED',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final reaction in WhosThatReaction.values)
                  _ReactionChip(
                    key: Key('wt-reaction-${reaction.name}'),
                    reaction: reaction,
                    selected: selectedReaction == reaction,
                    locked: selectedReaction != null,
                    onTap: selectedReaction == null
                        ? () {
                            AppFeedbackScope.maybeRead(context)?.playSelect();
                            onSelectReaction(reaction);
                          }
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReactionChip extends StatelessWidget {
  const _ReactionChip({
    super.key,
    required this.reaction,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final WhosThatReaction reaction;
  final bool selected;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Opacity(
      opacity: (!locked || selected) ? 1.0 : 0.42,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.electricPurple.withValues(alpha: 0.24)
                : scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected
                  ? AppColors.electricPurple
                  : scheme.outline.withValues(alpha: 0.8),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Text(
            reaction.displayLabel,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.warmCream : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
