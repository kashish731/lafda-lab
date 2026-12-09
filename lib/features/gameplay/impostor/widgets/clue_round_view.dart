import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/impostor_models.dart';
import '../../../../domain/models/player.dart';

/// Interactive turn-by-turn clue round view.
///
/// Tracks the active speaker clockwise from the randomised starting speaker,
/// supports optional short spoken-clue notes, and displays clue progress
/// without ever revealing roles or the secret word.
class ClueRoundView extends StatefulWidget {
  const ClueRoundView({
    super.key,
    required this.category,
    required this.startingSpeaker,
    required this.speakerOrder,
    required this.currentSpeaker,
    required this.currentLap,
    required this.recommendedLaps,
    required this.totalTurns,
    required this.completedTurns,
    required this.spokenInCurrentLap,
    required this.onClueGiven,
    required this.onSkipToDiscussion,
    required this.onSkipWord,
  });

  final String category;
  final Player startingSpeaker;
  final List<Player> speakerOrder;
  final Player? currentSpeaker;
  final int currentLap;
  final int recommendedLaps;
  final int totalTurns;
  final List<ImpostorClueTurn> completedTurns;
  final Set<String> spokenInCurrentLap;
  final ValueChanged<String?> onClueGiven;
  final VoidCallback onSkipToDiscussion;
  final VoidCallback onSkipWord;

  @override
  State<ClueRoundView> createState() => _ClueRoundViewState();
}

class _ClueRoundViewState extends State<ClueRoundView> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _handleClueGiven() {
    final note = _noteController.text.trim();
    _noteController.clear();
    AppFeedbackScope.maybeRead(context)?.playSelect();
    widget.onClueGiven(note.isEmpty ? null : note);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final speaker = widget.currentSpeaker;
    final progress = widget.totalTurns > 0
        ? (widget.completedTurns.length / widget.totalTurns).clamp(0.0, 1.0)
        : 1.0;
    final lapCopy = widget.recommendedLaps == 2
        ? '2 quick rounds of short clues around the room (tuned for 3–4 players).'
        : '1 round of short clues clockwise — no saying the secret word.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header & progress card.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'CLUE & DISCUSSION',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.lime,
                      ),
                    ),
                    Text(
                      'Lap ${widget.currentLap} of ${widget.recommendedLaps} · '
                      '${widget.completedTurns.length}/${widget.totalTurns}',
                      key: const Key('clue-progress-label'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Category: ${widget.category}',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  lapCopy,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: scheme.surfaceContainerHigh,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.lime,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Active speaker spotlight.
        if (speaker != null)
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            child: Container(
              key: ValueKey(
                'speaker-${speaker.id}-${widget.completedTurns.length}',
              ),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(
                  color: AppColors.electricPurple.withValues(alpha: 0.8),
                  width: 1.6,
                ),
              ),
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      PlayerAvatar(
                        nickname: speaker.nickname,
                        avatarIndex: speaker.avatarIndex,
                        size: 48,
                        highlighted: true,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SPEAKING NOW',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.electricPurple,
                              ),
                            ),
                            Text(
                              speaker.nickname,
                              key: const Key('active-speaker-name'),
                              style: theme.textTheme.headlineSmall,
                            ),
                            Text(
                              'Say one short clue out loud without naming the word.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    key: const Key('clue-note-input'),
                    controller: _noteController,
                    maxLength: 60,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _handleClueGiven(),
                    decoration: const InputDecoration(
                      labelText: 'Optional clue note (for group memory)',
                      hintText: 'e.g. "Late night", "Crispy"...',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TactilePress(
                    child: FilledButton.icon(
                      key: const Key('clue-given-button'),
                      onPressed: _handleClueGiven,
                      icon: const Icon(Icons.check_rounded),
                      label: Text(
                        widget.completedTurns.length + 1 >= widget.totalTurns
                            ? 'CLUE GIVEN · OPEN DISCUSSION'
                            : 'CLUE GIVEN · NEXT SPEAKER',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),

        // Turn-order roster chips.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SPEAKING ORDER (STARTS WITH ${widget.startingSpeaker.nickname.toUpperCase()})',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final player in widget.speakerOrder)
                      _SpeakerChip(
                        player: player,
                        isActive: speaker?.id == player.id,
                        hasSpoken: widget.spokenInCurrentLap.contains(
                          player.id,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),

        if (widget.completedTurns.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ClueHistoryCard(turns: widget.completedTurns),
        ],

        const SizedBox(height: AppSpacing.sm),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          children: [
            TextButton.icon(
              key: const Key('skip-to-discussion-button'),
              onPressed: widget.onSkipToDiscussion,
              icon: const Icon(Icons.forum_outlined, size: 18),
              label: const Text('Open discussion'),
            ),
            TextButton.icon(
              onPressed: widget.onSkipWord,
              icon: const Icon(Icons.skip_next_rounded, size: 18),
              label: const Text('Skip word & redeal'),
            ),
          ],
        ),
      ],
    );
  }
}

class _SpeakerChip extends StatelessWidget {
  const _SpeakerChip({
    required this.player,
    required this.isActive,
    required this.hasSpoken,
  });

  final Player player;
  final bool isActive;
  final bool hasSpoken;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final borderColor = isActive
        ? AppColors.electricPurple
        : hasSpoken
        ? AppColors.lime.withValues(alpha: 0.65)
        : scheme.outline.withValues(alpha: 0.6);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.electricPurple.withValues(alpha: 0.22)
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: borderColor, width: isActive ? 1.6 : 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlayerAvatar(
            nickname: player.nickname,
            avatarIndex: player.avatarIndex,
            size: 22,
            highlighted: isActive,
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Text(
            player.nickname,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
              color: isActive ? AppColors.warmCream : scheme.onSurface,
            ),
          ),
          if (hasSpoken && !isActive) ...[
            const SizedBox(width: AppSpacing.xs),
            const Icon(
              Icons.check_circle_rounded,
              size: 14,
              color: AppColors.lime,
            ),
          ],
        ],
      ),
    );
  }
}

/// Reusable clue history list shown during Clue Round and Discussion.
class ClueHistoryCard extends StatelessWidget {
  const ClueHistoryCard({super.key, required this.turns});

  final List<ImpostorClueTurn> turns;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      key: const Key('clue-history-card'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CLUE HISTORY',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final turn in turns)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PlayerAvatar(
                      nickname: turn.player.nickname,
                      avatarIndex: turn.player.avatarIndex,
                      size: 26,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${turn.player.nickname} · Lap ${turn.lapNumber}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            turn.note ?? 'Spoken clue given',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: turn.note != null
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                              fontStyle: turn.note == null
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                            ),
                          ),
                        ],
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
