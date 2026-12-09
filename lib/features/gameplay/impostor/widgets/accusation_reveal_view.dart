import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/prompts.dart';
import '../../shared/vote_tally_list.dart';

/// Dramatic accusation reveal shown after all private suspect votes are locked.
///
/// Displays ONLY aggregated vote totals and the leading suspect(s) — never
/// exposes voter-to-suspect mappings, the impostor's identity, or the secret
/// word prematurely.
class AccusationRevealView extends StatelessWidget {
  const AccusationRevealView({
    super.key,
    required this.tallies,
    required this.accusedPlayers,
    required this.wasTieVote,
    required this.playerCount,
  });

  final List<PlayerVoteTally> tallies;
  final List<Player> accusedPlayers;
  final bool wasTieVote;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final accusedIds = accusedPlayers.map((p) => p.id).toSet();
    final names = accusedPlayers.map((p) => p.nickname).join(' & ');

    return TweenAnimationBuilder<double>(
      key: const ValueKey('accusation-reveal-anim'),
      tween: Tween(begin: reducedMotion ? 1.0 : 0.94, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: AppColors.coral.withValues(alpha: 0.78),
                width: 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.coral.withValues(alpha: 0.14),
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
                  'THE GROUP HAS MADE ITS DECISION.',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.coral,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (accusedPlayers.isNotEmpty) ...[
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final suspect in accusedPlayers)
                        PlayerAvatar(
                          nickname: suspect.nickname,
                          avatarIndex: suspect.avatarIndex,
                          size: 52,
                          highlighted: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(
                  wasTieVote
                      ? 'SPLIT VOTE: ${names.toUpperCase()}'
                      : 'MOST SUSPECTED: ${names.toUpperCase()}!',
                  key: const Key('accusation-headline'),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.warmCream,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  wasTieVote
                      ? 'No single suspect won a strict majority of votes.'
                      : 'The room is pointing straight at $names. Ready to find '
                            'out if you nailed it?',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          VoteTallyList(
            tallies: tallies,
            maxPossibleVotes: playerCount,
            highlightedPlayerIds: accusedIds,
          ),
        ],
      ),
    );
  }
}
