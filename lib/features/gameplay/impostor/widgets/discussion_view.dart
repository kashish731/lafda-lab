import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/models/impostor_models.dart';
import '../../../../domain/models/player.dart';
import '../../shared/countdown_timer_card.dart';
import 'clue_round_view.dart';

/// Post-clue interrogation and group debate phase.
///
/// Includes a lightweight visual countdown timer and optional tap-to-grill
/// verbal question prompts. Purely in-person — never uses microphone or audio
/// recording.
class DiscussionView extends StatefulWidget {
  const DiscussionView({
    super.key,
    required this.category,
    required this.players,
    required this.clueTurns,
    required this.durationSeconds,
    required this.onSkipWord,
  });

  final String category;
  final List<Player> players;
  final List<ImpostorClueTurn> clueTurns;
  final int durationSeconds;
  final VoidCallback onSkipWord;

  @override
  State<DiscussionView> createState() => _DiscussionViewState();
}

class _DiscussionViewState extends State<DiscussionView> {
  static const List<String> _interrogationPrompts = [
    'Why did you choose that clue?',
    'What made you think of that word?',
    'Explain your last answer without giving the word away.',
    'Who else sounded suspicious to you, and why?',
  ];

  Player? _spotlightPlayer;
  int _promptIndex = 0;

  void _grillPlayer(Player player) {
    AppFeedbackScope.maybeRead(context)?.playSelect();
    setState(() {
      if (_spotlightPlayer?.id == player.id) {
        _promptIndex = (_promptIndex + 1) % _interrogationPrompts.length;
      } else {
        _spotlightPlayer = player;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Suspicion banner.
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: AppColors.coral.withValues(alpha: 0.72),
              width: 1.6,
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'THE CLUES ARE IN.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.coral,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Someone here is acting suspicious...',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Category: ${widget.category}. Debate out loud, press anyone '
                'who sounded vague, then lock in your private votes.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Shared responsive visual countdown timer card.
        CountdownTimerCard(
          key: const Key('discussion-timer-card'),
          durationSeconds: widget.durationSeconds,
          valueKey: const Key('discussion-timer-value'),
          toggleKey: const Key('discussion-timer-toggle'),
          resetKey: const Key('discussion-timer-reset'),
        ),
        const SizedBox(height: AppSpacing.md),

        // Optional tap-to-interrogate verbal prompt picker.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PUT SOMEONE ON THE SPOT (OPTIONAL)',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final player in widget.players)
                      InkWell(
                        key: Key('interrogate-${player.id}'),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        onTap: () => _grillPlayer(player),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm + 2,
                            vertical: AppSpacing.xs + 2,
                          ),
                          decoration: BoxDecoration(
                            color: _spotlightPlayer?.id == player.id
                                ? AppColors.coral.withValues(alpha: 0.2)
                                : scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: _spotlightPlayer?.id == player.id
                                  ? AppColors.coral
                                  : scheme.outline.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PlayerAvatar(
                                nickname: player.nickname,
                                avatarIndex: player.avatarIndex,
                                size: 22,
                                highlighted: _spotlightPlayer?.id == player.id,
                              ),
                              const SizedBox(width: AppSpacing.xs + 2),
                              Text(
                                player.nickname,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                if (_spotlightPlayer != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    key: const Key('interrogation-prompt-box'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppRadius.button),
                      border: Border.all(
                        color: AppColors.coral.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      'Ask ${_spotlightPlayer!.nickname}: '
                      '"${_interrogationPrompts[_promptIndex]}"',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        if (widget.clueTurns.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ClueHistoryCard(turns: widget.clueTurns),
        ],

        const SizedBox(height: AppSpacing.xs),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: widget.onSkipWord,
            icon: const Icon(Icons.skip_next_rounded, size: 18),
            label: const Text('Skip word & redeal'),
          ),
        ),
      ],
    );
  }
}
