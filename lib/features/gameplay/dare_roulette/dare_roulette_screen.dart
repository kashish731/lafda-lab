import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../app/night_recap_scope.dart';
import '../../../app/party_session_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/player_chip.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../data/local/game_deck_repository.dart';
import '../../../domain/games/bottle_spin_math.dart';
import '../../../domain/games/dare_roulette_engine.dart';
import '../../../domain/models/dare_category.dart';
import '../../../domain/models/game_definition.dart';
import '../../../domain/models/group_reaction.dart';
import '../../../domain/models/night_recap.dart';
import '../../../domain/models/player.dart';
import '../../../features/lobby/widgets/mood_option_card.dart';
import '../shared/game_recap_actions.dart';
import '../shared/gameplay_scaffold.dart';
import 'widgets/bottle_spinner_arena.dart';
import 'widgets/dare_challenge_view.dart';
import 'widgets/dare_reveal_view.dart';
import 'widgets/group_reaction_view.dart';
import 'widgets/mystery_dare_card.dart';

/// Custom easing curve: lively launch followed by a long suspenseful slowdown.
const Curve _bottleDecelerationCurve = Cubic(0.12, 0.88, 0.18, 1.0);

class DareRouletteScreen extends StatefulWidget {
  const DareRouletteScreen({
    super.key,
    this.repository,
    this.random,
    this.spinDuration = const Duration(milliseconds: 3000),
    this.cardFlipDuration = const Duration(milliseconds: 360),
  });

  final GameDeckRepository? repository;
  final Random? random;

  /// Configurable for deterministic fast widget tests.
  final Duration spinDuration;
  final Duration cardFlipDuration;

  @override
  State<DareRouletteScreen> createState() => _DareRouletteScreenState();
}

class _DareRouletteScreenState extends State<DareRouletteScreen>
    with SingleTickerProviderStateMixin {
  DareRouletteEngine? _engine;
  Object? _loadError;

  late final AnimationController _spinController = AnimationController(
    vsync: this,
    duration: widget.spinDuration,
  );
  Animation<double>? _angleAnimation;
  int? _lastSweptSector;

  @override
  void initState() {
    super.initState();
    _spinController.addListener(_onSpinTick);
    _spinController.addStatusListener(_onSpinStatus);
    _loadGame();
  }

  @override
  void dispose() {
    _spinController
      ..removeListener(_onSpinTick)
      ..removeStatusListener(_onSpinStatus)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadGame() async {
    setState(() => _loadError = null);
    try {
      final repo = widget.repository ?? GameDeckRepository.shared;
      final dares = await repo.loadDarePrompts();
      if (!mounted) return;
      final session = PartySessionScope.read(context).session;
      setState(() {
        _engine = DareRouletteEngine(
          players: session.roster.players,
          dares: dares,
          initialCategory: session.dareCategory,
          random: widget.random,
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error);
    }
  }

  void _startBottleSpin() {
    final engine = _engine;
    if (engine == null || engine.phase != DareRoulettePhase.readyToSpin) return;

    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    final plan = engine.startSpin();
    _lastSweptSector = BottleSpinMath.pointedPlayerIndex(
      plan.startAngle,
      engine.players.length,
    );

    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    _spinController.duration = reducedMotion
        ? const Duration(milliseconds: 200)
        : widget.spinDuration;

    _angleAnimation =
        Tween<double>(begin: plan.startAngle, end: plan.targetAngle).animate(
          CurvedAnimation(
            parent: _spinController,
            curve: _bottleDecelerationCurve,
          ),
        );

    setState(() {});
    _spinController.forward(from: 0);
  }

  void _onSpinTick() {
    final engine = _engine;
    final animation = _angleAnimation;
    if (engine == null || animation == null || !engine.isSpinning) return;

    final sector = BottleSpinMath.pointedPlayerIndex(
      animation.value,
      engine.players.length,
    );
    if (sector != _lastSweptSector) {
      _lastSweptSector = sector;
      AppFeedbackScope.maybeRead(context)?.playSpinTick();
    }
  }

  void _onSpinStatus(AnimationStatus status) {
    final engine = _engine;
    if (status != AnimationStatus.completed || engine == null) return;
    if (!engine.isSpinning) return;

    AppFeedbackScope.maybeRead(context)?.playReveal();
    setState(engine.completeSpin);
  }

  Future<void> _confirmSkip(DareRouletteEngine engine) async {
    AppFeedbackScope.maybeRead(context)?.playButtonTap();
    final shouldSkip = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Skip this dare?'),
        content: const Text(
          'Zero pressure — skipping is always fine and keeps the game rolling.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep dare'),
          ),
          FilledButton(
            key: const Key('confirm-skip-button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Skip dare'),
          ),
        ],
      ),
    );
    if ((shouldSkip ?? false) && mounted) {
      setState(engine.skipDare);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return GameplayScaffold(
        title: 'Dare Roulette',
        confirmExit: false,
        body: AppErrorState(
          title: 'Could not load dares',
          message: 'We hit a snag reading the offline dare deck. Tap below to try again.',
          onRetry: _loadGame,
        ),
      );
    }

    final engine = _engine;
    if (engine == null) {
      return const GameplayScaffold(
        title: 'Dare Roulette',
        confirmExit: false,
        body: AppLoadingState(message: 'Loading dares...'),
      );
    }

    final isGameOver = engine.phase == DareRoulettePhase.gameOver;
    final showArena =
        engine.phase == DareRoulettePhase.readyToSpin ||
        engine.phase == DareRoulettePhase.spinning ||
        engine.phase == DareRoulettePhase.playerRevealed;

    return GameplayScaffold(
      title: 'Dare Roulette',
      accentColor: AppColors.coral,
      confirmExit: !isGameOver,
      actions: [
        if (!isGameOver && engine.completedRounds > 0 && !engine.isSpinning)
          TextButton(
            key: const Key('dare-recap-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playGameComplete();
              setState(engine.finishGame);
              final now = DateTime.now();
              NightRecapScope.maybeRead(context)?.recordEntry(
                GameRecapEntry(
                  id: 'dr-${now.millisecondsSinceEpoch}-${engine.completedRounds}',
                  gameId: GameId.dareRoulette,
                  playedAt: now,
                  playerNames: [for (final p in engine.players) p.nickname],
                  roundsPlayed: engine.completedRounds,
                  headline:
                      '${engine.acceptedCount} dares completed · ${engine.skippedCount} skipped',
                  highlight:
                      'Category: ${engine.category.label} · ${engine.completedRounds} rounds played.',
                ),
              );
            },
            child: const Text('Recap'),
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.xs,
          AppSpacing.screen,
          AppSpacing.lg,
        ),
        children: [
          if (!isGameOver) ...[
            _DareRoundTopBar(
              roundNumber: engine.roundNumber,
              completedRounds: engine.completedRounds,
              category: engine.category,
              canChangeCategory: engine.phase == DareRoulettePhase.readyToSpin,
              onCategorySelected: (cat) {
                AppFeedbackScope.maybeRead(context)?.playSelect();
                PartySessionScope.read(context).selectDareCategory(cat);
                setState(() => engine.setCategory(cat));
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (showArena) ...[
            AnimatedBuilder(
              animation: _spinController,
              builder: (context, _) {
                final angle = engine.isSpinning
                    ? (_angleAnimation?.value ?? engine.bottleAngle)
                    : engine.bottleAngle;
                final swept = engine.isSpinning
                    ? BottleSpinMath.pointedPlayerIndex(
                        angle,
                        engine.players.length,
                      )
                    : null;
                return BottleSpinnerArena(
                  players: engine.players,
                  bottleAngle: angle,
                  isSpinning: engine.isSpinning,
                  highlightedPlayerIndex:
                      engine.phase == DareRoulettePhase.playerRevealed
                      ? engine.selectedPlayerIndex
                      : null,
                  sweptPlayerIndex: swept,
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: switch (engine.phase) {
                DareRoulettePhase.readyToSpin => const _SpinPromptBanner(
                  key: ValueKey('ready-banner'),
                ),
                DareRoulettePhase.spinning => const _SpinningStatusBanner(
                  key: ValueKey('spinning-banner'),
                ),
                DareRoulettePhase.playerRevealed => _PlayerChosenRevealCard(
                  key: ValueKey('reveal-${engine.selectedPlayer!.id}'),
                  player: engine.selectedPlayer!,
                ),
                _ => const SizedBox.shrink(),
              },
            ),
          ] else
            switch (engine.phase) {
              DareRoulettePhase.choosingMysteryCard => MysteryCardPicker(
                key: ValueKey('mystery-round-${engine.roundNumber}'),
                player: engine.selectedPlayer!,
                category: engine.category,
                options: engine.mysteryOptions,
                flipDuration: widget.cardFlipDuration,
                onCardChosen: (index) {
                  if (!mounted ||
                      engine.phase != DareRoulettePhase.choosingMysteryCard) {
                    return;
                  }
                  setState(() => engine.selectMysteryCard(index));
                },
              ),
              DareRoulettePhase.dareRevealed => DareRevealView(
                player: engine.selectedPlayer!,
                dare: engine.currentDare!,
                canReroll: engine.canReroll,
              ),
              DareRoulettePhase.challengeInProgress => DareChallengeView(
                player: engine.selectedPlayer!,
                dare: engine.currentDare!,
              ),
              DareRoulettePhase.groupReaction => GroupReactionView(
                player: engine.selectedPlayer!,
                onSelectReaction: (reaction) =>
                    setState(() => engine.submitReaction(reaction)),
                onSkipReaction: () => setState(engine.skipReaction),
              ),
              DareRoulettePhase.roundComplete => _RoundCompleteCard(
                record: engine.latestRecord!,
              ),
              DareRoulettePhase.gameOver => _DareSummaryView(engine: engine),
              _ => const SizedBox.shrink(),
            },
        ],
      ),
      bottomBar: _buildBottomBar(context, engine),
    );
  }

  Widget? _buildBottomBar(BuildContext context, DareRouletteEngine engine) {
    final content = switch (engine.phase) {
      DareRoulettePhase.choosingMysteryCard ||
      DareRoulettePhase.groupReaction => null,
      DareRoulettePhase.readyToSpin ||
      DareRoulettePhase.spinning => TactilePress(
        enabled: !engine.isSpinning,
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('spin-bottle-button'),
            onPressed: engine.isSpinning ? null : _startBottleSpin,
            icon: Icon(
              engine.isSpinning
                  ? Icons.hourglass_top_rounded
                  : Icons.rotate_right_rounded,
            ),
            label: Text(engine.isSpinning ? 'SPINNING...' : 'SPIN'),
          ),
        ),
      ),
      DareRoulettePhase.playerRevealed => TactilePress(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('pick-fate-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playSelect();
              setState(engine.beginMysterySelection);
            },
            icon: const Icon(Icons.style_rounded),
            label: const Text('PICK YOUR FATE'),
          ),
        ),
      ),
      DareRoulettePhase.dareRevealed => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TactilePress(
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('accept-dare-button'),
                onPressed: () {
                  AppFeedbackScope.maybeRead(context)?.playSelect();
                  setState(engine.acceptDare);
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('ACCEPT'),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('reroll-dare-button'),
                  onPressed: engine.canReroll
                      ? () {
                          AppFeedbackScope.maybeRead(context)?.playSelect();
                          setState(engine.rerollDare);
                        }
                      : null,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(engine.canReroll ? 'REROLL' : 'REROLLED'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('skip-dare-button'),
                  onPressed: () => _confirmSkip(engine),
                  icon: const Icon(Icons.skip_next_rounded, size: 18),
                  label: const Text('SKIP'),
                ),
              ),
            ],
          ),
        ],
      ),
      DareRoulettePhase.challengeInProgress => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TactilePress(
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('complete-dare-button'),
                onPressed: () {
                  AppFeedbackScope.maybeRead(context)?.playReveal();
                  setState(engine.completeChallenge);
                },
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('CHALLENGE DONE!'),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              key: const Key('skip-active-dare-button'),
              onPressed: () => _confirmSkip(engine),
              child: const Text('Skip instead'),
            ),
          ),
        ],
      ),
      DareRoulettePhase.roundComplete => TactilePress(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('next-round-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playButtonTap();
              setState(engine.nextRound);
            },
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('NEXT ROUND'),
          ),
        ),
      ),
      DareRoulettePhase.gameOver => GameRecapActions(
        playAgainLabel: 'PLAY AGAIN',
        onPlayAgain: () => setState(engine.playAgain),
      ),
    };

    if (content == null) return null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        AppSpacing.md,
      ),
      child: content,
    );
  }
}

class _DareRoundTopBar extends StatelessWidget {
  const _DareRoundTopBar({
    required this.roundNumber,
    required this.completedRounds,
    required this.category,
    required this.canChangeCategory,
    required this.onCategorySelected,
  });

  final int roundNumber;
  final int completedRounds;
  final DareCategory category;
  final bool canChangeCategory;
  final ValueChanged<DareCategory> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Round $roundNumber', style: theme.textTheme.titleMedium),
            const Spacer(),
            Text(
              completedRounds == 0
                  ? 'First spin'
                  : '$completedRounds round${completedRounds == 1 ? '' : 's'} done',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final cat in DareCategory.values)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    key: Key('dare-cat-chip-${cat.name}'),
                    selected: category == cat,
                    onSelected: canChangeCategory
                        ? (_) => onCategorySelected(cat)
                        : null,
                    selectedColor: cat.accent.withValues(alpha: 0.22),
                    side: BorderSide(
                      color: category == cat
                          ? cat.accent
                          : scheme.outline.withValues(alpha: 0.8),
                    ),
                    label: Text(
                      cat.label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: category == cat
                            ? cat.accent
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (canChangeCategory) ...[
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            '${category.intensityLabel} · ${category.description}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _SpinPromptBanner extends StatelessWidget {
  const _SpinPromptBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 4,
        ),
        child: Row(
          children: [
            const Icon(Icons.touch_app_rounded, color: AppColors.coral),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Text(
                'Place the phone in the middle and hit SPIN to pick who is up next.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpinningStatusBanner extends StatelessWidget {
  const _SpinningStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Text(
          'Who is it going to land on...',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(color: AppColors.lime),
        ),
      ),
    );
  }
}

class _PlayerChosenRevealCard extends StatelessWidget {
  const _PlayerChosenRevealCard({super.key, required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reducedMotion ? 1.0 : 0.92, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md + 2),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.lime, width: 1.8),
          boxShadow: [
            BoxShadow(
              color: AppColors.lime.withValues(alpha: 0.16),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            PlayerAvatar(
              nickname: player.nickname,
              avatarIndex: player.avatarIndex,
              size: 52,
              highlighted: true,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'THE BOTTLE HAS CHOSEN...',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.lime,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${player.nickname.toUpperCase()}!',
                    style: theme.textTheme.headlineSmall,
                    overflow: TextOverflow.ellipsis,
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

class _RoundCompleteCard extends StatelessWidget {
  const _RoundCompleteCard({required this.record});

  final DareTurnRecord record;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accepted = record.accepted;
    final reaction = record.reaction;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            if (reaction != null)
              Text(reaction.emoji, style: const TextStyle(fontSize: 44))
            else
              Icon(
                accepted
                    ? Icons.emoji_events_rounded
                    : Icons.sentiment_satisfied_rounded,
                size: 46,
                color: accepted ? AppColors.lime : scheme.onSurfaceVariant,
              ),
            const SizedBox(height: AppSpacing.md),
            if (reaction != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 4,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.lime.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'RATED ${reaction.label}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Text(
              accepted
                  ? 'Respect, ${record.player.nickname}!'
                  : 'Skipped with zero drama',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              accepted
                  ? 'Round ${record.roundNumber} in the books. Ready to spin for the next player?'
                  : '${record.player.nickname} passed on that one. Spin again to keep the night moving.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DareSummaryView extends StatelessWidget {
  const _DareSummaryView({required this.engine});

  final DareRouletteEngine engine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ROULETTE RECAP',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${engine.acceptedCount} dare${engine.acceptedCount == 1 ? '' : 's'} completed',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${engine.skippedCount} skipped with grace across '
                  '${engine.completedRounds} spin${engine.completedRounds == 1 ? '' : 's'}.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final reaction in GroupReaction.values)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          '${reaction.emoji} ${engine.reactionCount(reaction)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                for (final (index, player) in engine.players.indexed) ...[
                  if (index > 0) const Divider(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: PlayerChip(player: player, index: index),
                        ),
                      ),
                      Text(
                        '${engine.acceptedByPlayer(player.id)} completed',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
