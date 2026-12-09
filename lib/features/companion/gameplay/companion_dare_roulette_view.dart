import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/companion/companion_models.dart';
import '../../../domain/models/dare_category.dart';
import '../../../domain/models/group_reaction.dart';
import '../../gameplay/dare_roulette/widgets/bottle_spinner_arena.dart';
import '../../gameplay/shared/countdown_timer_card.dart';

/// Multi-phone synchronized view for *Dare Roulette*.
///
/// Every phone animates the bottle to the exact same predetermined angle; only
/// the chosen player (or host override) selects a mystery card and acts on the
/// dare, while everyone reacts simultaneously from their own phones.
class CompanionDareRouletteView extends StatefulWidget {
  const CompanionDareRouletteView({
    super.key,
    required this.snapshot,
    required this.state,
    required this.onAction,
    required this.onBackToLobby,
  });

  final CompanionRoomSnapshot snapshot;
  final Map<String, dynamic> state;
  final void Function(String action, [Map<String, dynamic> payload]) onAction;
  final VoidCallback onBackToLobby;

  @override
  State<CompanionDareRouletteView> createState() =>
      _CompanionDareRouletteViewState();
}

class _CompanionDareRouletteViewState extends State<CompanionDareRouletteView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  Animation<double>? _angleAnim;
  int _lastAnimatedSpinId = 0;

  @override
  void initState() {
    super.initState();
    _syncSpinAnimation();
  }

  @override
  void didUpdateWidget(covariant CompanionDareRouletteView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSpinAnimation();
  }

  void _syncSpinAnimation() {
    final spinId = (widget.state['spinId'] as num? ?? 0).toInt();
    final plan = widget.state['spinPlan'] as Map<String, dynamic>?;
    if (plan != null && spinId > _lastAnimatedSpinId) {
      _lastAnimatedSpinId = spinId;
      final start = (plan['startAngle'] as num).toDouble();
      final target = (plan['targetAngle'] as num).toDouble();
      _angleAnim = Tween<double>(begin: start, end: target).animate(
        CurvedAnimation(
          parent: _spinController,
          curve: const Cubic(0.12, 0.88, 0.18, 1.0),
        ),
      );
      _spinController.forward(from: 0).then((_) {
        if (mounted) AppFeedbackScope.maybeRead(context)?.playReveal();
      });
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final phase = widget.state['phase'] as String;
    final roundNumber = (widget.state['roundNumber'] as num).toInt();
    final category = DareCategory.values.byName(
      widget.state['category'] as String,
    );
    final isHost = widget.snapshot.isViewerHost;
    final selectedId = widget.state['selectedPlayerId'] as String?;
    final selectedPlayer = selectedId == null
        ? null
        : widget.snapshot.playerById(selectedId);
    final isChosenPlayer = selectedId == widget.snapshot.viewerPlayerId;
    final canActForChosen = isChosenPlayer || isHost;
    final bottleAngle = (widget.state['bottleAngle'] as num? ?? 0).toDouble();
    final completedRounds = (widget.state['completedRounds'] as num).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (phase != 'gameOver') ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Round $roundNumber · ${category.label}',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (isHost && completedRounds > 0)
                TextButton(
                  onPressed: () => widget.onAction('finishGame'),
                  child: const Text('Recap'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        if (phase == 'readyToSpin' || phase == 'playerRevealed') ...[
          AnimatedBuilder(
            animation: _spinController,
            builder: (context, _) {
              final angle = _angleAnim?.value ?? bottleAngle;
              final spinning = _spinController.isAnimating;
              final highlightedIndex = (!spinning && selectedId != null)
                  ? widget.snapshot.players.indexWhere(
                      (p) => p.id == selectedId,
                    )
                  : null;
              return BottleSpinnerArena(
                players: widget.snapshot.players,
                bottleAngle: angle,
                isSpinning: spinning,
                highlightedPlayerIndex:
                    (highlightedIndex != null && highlightedIndex >= 0)
                    ? highlightedIndex
                    : null,
              );
            },
          ),
          if (phase == 'readyToSpin') ...[
            const SizedBox(height: AppSpacing.md),
            TactilePress(
              child: FilledButton.icon(
                key: const Key('companion-dare-spin-button'),
                onPressed: () {
                  AppFeedbackScope.maybeRead(context)?.playButtonTap();
                  widget.onAction('spinBottle');
                },
                icon: const Icon(Icons.rotate_right_rounded),
                label: const Text('SPIN THE BOTTLE'),
              ),
            ),
          ],
          if (phase == 'readyToSpin' && isHost) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final c in DareCategory.values)
                  ChoiceChip(
                    selected: c == category,
                    label: Text(c.label),
                    onSelected: (_) =>
                        widget.onAction('setCategory', {'category': c.name}),
                  ),
              ],
            ),
          ],
          if (phase == 'playerRevealed' && selectedPlayer != null) ...[
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    Text(
                      'THE BOTTLE HAS CHOSEN...',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.coral,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    PlayerAvatar(
                      nickname: selectedPlayer.nickname,
                      avatarIndex: selectedPlayer.avatarIndex,
                      size: 56,
                      highlighted: true,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${selectedPlayer.nickname.toUpperCase()}! 👀',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (canActForChosen)
                      TactilePress(
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const Key('companion-dare-pick-fate'),
                            onPressed: () {
                              AppFeedbackScope.maybeRead(context)?.playSelect();
                              widget.onAction('beginMysterySelection');
                            },
                            icon: const Icon(Icons.style_rounded),
                            label: const Text('PICK YOUR FATE'),
                          ),
                        ),
                      )
                    else
                      Text(
                        'Waiting for ${selectedPlayer.nickname} to draw mystery cards...',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ] else if (phase == 'choosingMysteryCard' &&
            selectedPlayer != null) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'PICK YOUR FATE.',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.lime,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    isChosenPlayer
                        ? 'Tap one of the 3 mystery cards to seal your dare!'
                        : '${selectedPlayer.nickname} is picking a mystery card...',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      for (
                        var i = 0;
                        i < (widget.state['mysteryCardCount'] as num).toInt();
                        i++
                      )
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: i < 2 ? AppSpacing.sm : 0,
                            ),
                            child: TactilePress(
                              enabled: canActForChosen,
                              child: OutlinedButton(
                                key: Key('companion-mystery-card-$i'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 112),
                                ),
                                onPressed: canActForChosen
                                    ? () {
                                        AppFeedbackScope.maybeRead(context)
                                            ?.playReveal();
                                        widget.onAction('selectMysteryCard', {
                                          'cardIndex': i,
                                        });
                                      }
                                    : null,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.auto_awesome_rounded,
                                      color: AppColors.lime,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text('#${i + 1}'),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ] else if ((phase == 'dareRevealed' ||
                phase == 'challengeInProgress') &&
            selectedPlayer != null) ...[
          _buildActiveDare(context, selectedPlayer, phase, canActForChosen),
        ] else if (phase == 'groupReaction') ...[
          _buildGroupReactions(context, isHost),
        ] else if (phase == 'roundComplete') ...[
          _buildRoundComplete(context, isHost),
        ] else if (phase == 'gameOver') ...[
          _buildGameOver(context, isHost),
        ],
      ],
    );
  }

  Widget _buildActiveDare(
    BuildContext context,
    dynamic selectedPlayer,
    String phase,
    bool canAct,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dare = widget.state['activeDare'] as Map<String, dynamic>;
    final canReroll = widget.state['canReroll'] == true;
    final duration = dare['durationSeconds'] as num?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.coral, width: 1.6),
          ),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                phase == 'challengeInProgress'
                    ? 'STAGE IS YOURS'
                    : 'YOUR FATE HAS BEEN SEALED.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.coral,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                "${selectedPlayer.nickname}'s challenge",
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                dare['text'] as String,
                style: theme.textTheme.headlineSmall,
              ),
            ],
          ),
        ),
        if (phase == 'challengeInProgress' && duration != null) ...[
          const SizedBox(height: AppSpacing.md),
          CountdownTimerCard(durationSeconds: duration.toInt()),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (canAct && phase == 'dareRevealed') ...[
          FilledButton.icon(
            key: const Key('companion-dare-accept'),
            onPressed: () => widget.onAction('acceptDare'),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('ACCEPT'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: canReroll
                      ? () => widget.onAction('rerollDare')
                      : null,
                  child: Text(canReroll ? 'REROLL' : 'REROLLED'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => widget.onAction('skipDare'),
                  child: const Text('SKIP'),
                ),
              ),
            ],
          ),
        ] else if (canAct && phase == 'challengeInProgress') ...[
          FilledButton.icon(
            key: const Key('companion-dare-complete'),
            onPressed: () => widget.onAction('completeChallenge'),
            icon: const Icon(Icons.check_circle_rounded),
            label: const Text('CHALLENGE DONE!'),
          ),
          TextButton(
            onPressed: () => widget.onAction('skipDare'),
            child: const Text('Skip instead'),
          ),
        ] else
          Text(
            'Watching ${selectedPlayer.nickname} take the stage...',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }

  Widget _buildGroupReactions(BuildContext context, bool isHost) {
    final theme = Theme.of(context);
    final counts =
        widget.state['reactionCounts'] as Map<String, dynamic>? ?? {};
    final viewerReaction = widget.state['viewerReaction'] as String?;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'CROWD VERDICT',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.lime,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Everyone rate that performance from your phone!',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final r in GroupReaction.values)
                  ChoiceChip(
                    selected: viewerReaction == r.name,
                    label: Text(
                      '${r.emoji} ${r.label}'
                      '${(counts[r.name] ?? 0) > 0 ? ' (${counts[r.name]})' : ''}',
                    ),
                    onSelected: viewerReaction == null
                        ? (_) {
                            AppFeedbackScope.maybeRead(context)?.playSelect();
                            widget.onAction('submitReaction', {
                              'reaction': r.name,
                            });
                          }
                        : null,
                  ),
              ],
            ),
            if (isHost) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () => widget.onAction('finishReactions'),
                child: const Text('LOCK REACTIONS'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRoundComplete(BuildContext context, bool isHost) {
    final theme = Theme.of(context);
    final latest = widget.state['latestRecord'] as Map<String, dynamic>?;
    final skipped = latest?['skipped'] == true;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              skipped ? 'Skipped with zero drama' : 'Round complete!',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.md),
            if (isHost)
              FilledButton.icon(
                key: const Key('companion-dare-next-round'),
                onPressed: () => widget.onAction('nextRound'),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('NEXT ROUND'),
              )
            else
              const Text('Waiting for the host to start the next round...'),
          ],
        ),
      ),
    );
  }

  Widget _buildGameOver(BuildContext context, bool isHost) {
    final theme = Theme.of(context);
    final accepted = (widget.state['acceptedCount'] as num).toInt();
    final skipped = (widget.state['skippedCount'] as num).toInt();
    final rerolls = (widget.state['rerollCount'] as num).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DARE ROULETTE RECAP',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.coral,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '$accepted completed · $skipped skipped · $rerolls rerolls',
                  style: theme.textTheme.titleLarge,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (isHost) ...[
          FilledButton.icon(
            onPressed: () => widget.onAction('playAgain'),
            icon: const Icon(Icons.replay_rounded),
            label: const Text('PLAY AGAIN'),
          ),
          TextButton(
            onPressed: widget.onBackToLobby,
            child: const Text('Back to room lobby'),
          ),
        ],
      ],
    );
  }
}
