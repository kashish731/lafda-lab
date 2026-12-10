import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../app/night_recap_scope.dart';
import '../../../app/party_session_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/arcade_button.dart';
import '../../../core/widgets/arcade_surface.dart';
import '../../../core/widgets/celebration_burst_overlay.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/player_chip.dart';
import '../../../core/widgets/shared_trophy_card.dart';
import '../../../core/widgets/stage_backdrop.dart';
import '../../../core/widgets/sticker_stamp.dart';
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
import 'bottle_spin_physics.dart';
import 'widgets/bottle_spinner_arena.dart';
import 'widgets/dare_challenge_view.dart';
import 'widgets/dare_reveal_view.dart';
import 'widgets/group_reaction_view.dart';
import 'widgets/mystery_dare_card.dart';

const Curve _bottleDecelerationCurve = RealisticBottleSpinCurve();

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

  final ScrollController _scrollController = ScrollController();
  late final AnimationController _spinController = AnimationController(
    vsync: this,
    duration: widget.spinDuration,
  );
  Animation<double>? _angleAnimation;
  Curve _activeSpinCurve = _bottleDecelerationCurve;
  int? _lastSweptSector;

  void _resetScroll() {
    if (!_scrollController.hasClients) return;
    _scrollController.jumpTo(0);
  }

  void _advancePhase(VoidCallback mutation) {
    setState(mutation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _resetScroll();
    });
  }

  @override
  void initState() {
    super.initState();
    _spinController.addListener(_onSpinTick);
    _spinController.addStatusListener(_onSpinStatus);
    _loadGame();
  }

  @override
  void dispose() {
    _scrollController.dispose();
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
    _activeSpinCurve = reducedMotion
        ? Curves.easeOut
        : _bottleDecelerationCurve;
    _spinController.duration = reducedMotion
        ? const Duration(milliseconds: 200)
        : widget.spinDuration;

    _angleAnimation =
        Tween<double>(begin: plan.startAngle, end: plan.targetAngle).animate(
          CurvedAnimation(parent: _spinController, curve: _activeSpinCurve),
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
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          backgroundColor: const Color(0xFF211134),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card + 4),
            side: const BorderSide(color: Color(0x88D9B36C), width: 1.5),
          ),
          icon: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.electricPurple.withValues(alpha: 0.22),
              border: Border.all(
                color: AppColors.electricPurple.withValues(alpha: 0.72),
              ),
            ),
            child: const Icon(
              Icons.skip_next_rounded,
              color: AppColors.warmCream,
              size: 26,
            ),
          ),
          title: Text(
            'Skip this dare?',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(color: AppColors.white),
          ),
          content: Text(
            'Zero pressure — skipping is always fine and keeps the game rolling.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.warmCream,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm + 2,
                ),
              ),
              child: const Text('Keep dare'),
            ),
            FilledButton(
              key: const Key('confirm-skip-button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.coral,
                foregroundColor: AppColors.obsidian,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md + 4,
                  vertical: AppSpacing.sm + 2,
                ),
              ),
              child: const Text('Skip dare'),
            ),
          ],
        );
      },
    );
    if ((shouldSkip ?? false) && mounted) {
      _advancePhase(engine.skipDare);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return GameplayScaffold(
        title: 'Dare Roulette',
        stage: StageTheme.darePit,
        accentColor: AppColors.coral,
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
        stage: StageTheme.darePit,
        accentColor: AppColors.coral,
        confirmExit: false,
        body: AppLoadingState(message: 'Loading dares...'),
      );
    }

    final hostPlayerId = PartySessionScope.of(context).session.hostPlayer?.id;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final isGameOver = engine.phase == DareRoulettePhase.gameOver;
    final showArena =
        engine.phase == DareRoulettePhase.readyToSpin ||
        engine.phase == DareRoulettePhase.spinning ||
        engine.phase == DareRoulettePhase.playerRevealed;

    return GameplayScaffold(
      title: 'Dare Roulette',
      stage: StageTheme.darePit,
      accentColor: AppColors.coral,
      confirmExit: !isGameOver,
      actions: [
        if (!isGameOver && engine.completedRounds > 0 && !engine.isSpinning)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: TextButton.icon(
              key: const Key('dare-recap-button'),
              onPressed: () {
                AppFeedbackScope.maybeRead(context)?.playGameComplete();
                _advancePhase(engine.finishGame);
                final now = DateTime.now();
                final accepted = engine.acceptedCount;
                final rounds = engine.completedRounds;
                var topAccepted = 0;
                for (final player in engine.players) {
                  final count = engine.acceptedByPlayer(player.id);
                  if (count > topAccepted) topAccepted = count;
                }
                final mvps = topAccepted > 0
                    ? [
                        for (final player in engine.players)
                          if (engine.acceptedByPlayer(player.id) == topAccepted)
                            player.nickname,
                      ]
                    : const <String>[];
                NightRecapScope.maybeRead(context)?.recordEntry(
                  GameRecapEntry(
                    id: 'dr-${now.millisecondsSinceEpoch}-$rounds',
                    gameId: GameId.dareRoulette,
                    playedAt: now,
                    playerNames: [for (final p in engine.players) p.nickname],
                    roundsPlayed: rounds,
                    headline:
                        '$accepted ${accepted == 1 ? 'dare' : 'dares'} completed · '
                        '${engine.skippedCount} skipped',
                    highlight:
                        'Category: ${engine.category.label} · '
                        '$rounds ${rounds == 1 ? 'round' : 'rounds'} played.',
                    awardTitle: mvps.isNotEmpty ? 'Dare MVP' : null,
                    awardRecipients: mvps,
                  ),
                );
              },
              style: TextButton.styleFrom(
                foregroundColor: AppColors.lime,
                backgroundColor: AppColors.lime.withValues(alpha: 0.12),
                side: BorderSide(color: AppColors.lime.withValues(alpha: 0.45)),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 4,
                  vertical: 6,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              icon: const Icon(Icons.emoji_events_rounded, size: 15),
              label: const Text('Recap'),
            ),
          ),
      ],
      body: ListView(
        controller: _scrollController,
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
            const SizedBox(height: AppSpacing.md - 2),
          ],
          if (showArena)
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
                final telemetry = BottleSpinTelemetry.sample(
                  t: _spinController.value,
                  curve: _activeSpinCurve,
                  isSpinning: engine.isSpinning,
                  reducedMotion: reducedMotion,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BottleSpinnerArena(
                      players: engine.players,
                      bottleAngle: angle,
                      isSpinning: engine.isSpinning,
                      highlightedPlayerIndex:
                          engine.phase == DareRoulettePhase.playerRevealed
                          ? engine.selectedPlayerIndex
                          : null,
                      sweptPlayerIndex: swept,
                      telemetry: telemetry,
                      categoryAccent: engine.category.accent,
                      hostPlayerId: hostPlayerId,
                      onTapBottle: engine.phase == DareRoulettePhase.readyToSpin
                          ? _startBottleSpin
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    AnimatedSwitcher(
                      duration: AppMotion.effectiveDuration(
                        context,
                        AppMotion.standard,
                      ),
                      child: switch (engine.phase) {
                        DareRoulettePhase.readyToSpin => _SpinPromptBanner(
                          key: const ValueKey('ready-banner'),
                          accent: engine.category.accent,
                        ),
                        DareRoulettePhase.spinning => _SpinningStatusBanner(
                          key: const ValueKey('spinning-banner'),
                          sweptPlayer: swept != null
                              ? engine.players[swept]
                              : null,
                        ),
                        DareRoulettePhase.playerRevealed =>
                          _PlayerChosenRevealCard(
                            key: ValueKey(
                              'reveal-r${engine.roundNumber}-${engine.selectedPlayer!.id}',
                            ),
                            player: engine.selectedPlayer!,
                          ),
                        _ => const SizedBox.shrink(),
                      },
                    ),
                  ],
                );
              },
            )
          else
            AnimatedSwitcher(
              duration: AppMotion.effectiveDuration(
                context,
                AppMotion.standard,
              ),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: KeyedSubtree(
                key: ValueKey(
                  'phase-${engine.phase.name}-r${engine.roundNumber}',
                ),
                child: switch (engine.phase) {
                  DareRoulettePhase.choosingMysteryCard => MysteryCardPicker(
                    key: ValueKey('mystery-round-${engine.roundNumber}'),
                    player: engine.selectedPlayer!,
                    category: engine.category,
                    options: engine.mysteryOptions,
                    flipDuration: widget.cardFlipDuration,
                    onCardChosen: (index) {
                      if (!mounted ||
                          engine.phase !=
                              DareRoulettePhase.choosingMysteryCard) {
                        return;
                      }
                      AppFeedbackScope.maybeRead(context)?.playReveal();
                      _advancePhase(() => engine.selectMysteryCard(index));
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
                        _advancePhase(() => engine.submitReaction(reaction)),
                    onSkipReaction: () => _advancePhase(engine.skipReaction),
                  ),
                  DareRoulettePhase.roundComplete => _RoundCompleteCard(
                    record: engine.latestRecord!,
                  ),
                  DareRoulettePhase.gameOver => _DareSummaryView(
                    engine: engine,
                  ),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
        ],
      ),
      bottomBar: _buildBottomBar(context, engine),
    );
  }

  Widget? _buildBottomBar(BuildContext context, DareRouletteEngine engine) {
    final secondaryShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button + 4),
    );

    final content = switch (engine.phase) {
      DareRoulettePhase.choosingMysteryCard ||
      DareRoulettePhase.groupReaction => null,
      DareRoulettePhase.readyToSpin ||
      DareRoulettePhase.spinning => ArcadeButton(
        buttonKey: const Key('spin-bottle-button'),
        label: engine.isSpinning ? 'SPINNING...' : 'SPIN',
        icon: engine.isSpinning
            ? Icons.hourglass_top_rounded
            : Icons.rotate_right_rounded,
        tone: ArcadeTone.coral,
        height: 60,
        onPressed: engine.isSpinning ? null : _startBottleSpin,
      ),
      DareRoulettePhase.playerRevealed => ArcadeButton(
        buttonKey: const Key('pick-fate-button'),
        label: 'PICK YOUR FATE',
        icon: Icons.style_rounded,
        tone: ArcadeTone.lime,
        height: 58,
        onPressed: () {
          AppFeedbackScope.maybeRead(context)?.playSelect();
          _advancePhase(engine.beginMysterySelection);
        },
      ),
      DareRoulettePhase.dareRevealed => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ArcadeButton(
            buttonKey: const Key('accept-dare-button'),
            label: 'ACCEPT',
            icon: Icons.play_arrow_rounded,
            tone: ArcadeTone.lime,
            height: 58,
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playSelect();
              _advancePhase(engine.acceptDare);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('reroll-dare-button'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    backgroundColor: engine.canReroll
                        ? const Color(0xCC221238)
                        : const Color(0x66160C24),
                    foregroundColor: engine.canReroll
                        ? const Color(0xFFF3DAA2)
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    disabledForegroundColor: Theme.of(context)
                        .colorScheme
                        .onSurfaceVariant
                        .withValues(alpha: 0.65),
                    side: BorderSide(
                      color: engine.canReroll
                          ? const Color(0xB3E9C982)
                          : Colors.white.withValues(alpha: 0.14),
                      width: engine.canReroll ? 1.5 : 1.0,
                    ),
                    shape: secondaryShape,
                  ),
                  onPressed: engine.canReroll
                      ? () {
                          AppFeedbackScope.maybeRead(context)?.playCardFlip();
                          setState(engine.rerollDare);
                        }
                      : null,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(engine.canReroll ? 'REROLL' : 'REROLLED'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('skip-dare-button'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    backgroundColor: const Color(0xCC221238),
                    foregroundColor: AppColors.warmCream,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.24),
                      width: 1.3,
                    ),
                    shape: secondaryShape,
                  ),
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
          ArcadeButton(
            buttonKey: const Key('complete-dare-button'),
            label: 'CHALLENGE DONE!',
            icon: Icons.check_circle_rounded,
            tone: ArcadeTone.lime,
            height: 58,
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playReveal();
              _advancePhase(engine.completeChallenge);
            },
          ),
          const SizedBox(height: 2),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              key: const Key('skip-active-dare-button'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.warmCream.withValues(alpha: 0.78),
              ),
              onPressed: () => _confirmSkip(engine),
              child: const Text('Skip instead'),
            ),
          ),
        ],
      ),
      DareRoulettePhase.roundComplete => ArcadeButton(
        buttonKey: const Key('next-round-button'),
        label: 'NEXT ROUND',
        icon: Icons.arrow_forward_rounded,
        tone: ArcadeTone.coral,
        height: 58,
        onPressed: () {
          AppFeedbackScope.maybeRead(context)?.playButtonTap();
          _advancePhase(engine.nextRound);
        },
      ),
      DareRoulettePhase.gameOver => GameRecapActions(
        playAgainLabel: 'PLAY AGAIN',
        onPlayAgain: () => _advancePhase(engine.playAgain),
      ),
    };

    if (content == null) return null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xs + 2,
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
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xCC1C0D26),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: const Color(0x88E9C982),
                    width: 1.1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: category.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Round $roundNumber',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTextStyles.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs + 2,
                runSpacing: AppSpacing.xs,
                children: [
                  if (!canChangeCategory)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: category.accent.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: category.accent.withValues(alpha: 0.78),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(category.icon, size: 13, color: AppColors.white),
                          const SizedBox(width: 4),
                          Text(
                            category.label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    completedRounds == 0
                        ? 'First spin'
                        : '$completedRounds round${completedRounds == 1 ? '' : 's'} done',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.warmCream.withValues(alpha: 0.78),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (canChangeCategory) ...[
          const SizedBox(height: AppSpacing.sm + 2),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, cat) in DareCategory.values.indexed)
                  Padding(
                    padding: EdgeInsets.only(
                      right: i == DareCategory.values.length - 1 ? 0 : 6,
                    ),
                    child: _HeatCategoryPill(
                      key: Key('dare-cat-chip-${cat.name}'),
                      category: cat,
                      selected: category == cat,
                      onTap: () => onCategorySelected(cat),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs + 3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _IntensityDots(
                level: DareCategory.values.indexOf(category) + 1,
                color: category.accent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  '${category.intensityLabel} · ${category.description}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _HeatCategoryPill extends StatelessWidget {
  const _HeatCategoryPill({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final DareCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = category.accent;
    return Semantics(
      button: true,
      selected: selected,
      label: '${category.label} dares',
      child: TactilePress(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: AnimatedContainer(
              duration: AppMotion.effectiveDuration(context, AppMotion.fast),
              padding: const EdgeInsets.symmetric(
                horizontal: 10.5,
                vertical: 7.5,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                gradient: selected
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withValues(alpha: 0.44),
                          accent.withValues(alpha: 0.22),
                        ],
                      )
                    : null,
                color: selected ? null : const Color(0xC21A0E26),
                border: Border.all(
                  color: selected
                      ? accent
                      : Colors.white.withValues(alpha: 0.16),
                  width: selected ? 1.7 : 1.0,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.34),
                          blurRadius: 12,
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    category.icon,
                    size: 13.5,
                    color: selected
                        ? AppColors.white
                        : accent.withValues(alpha: 0.84),
                  ),
                  const SizedBox(width: 4.5),
                  Text(
                    category.label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? AppColors.white
                          : AppColors.warmCream.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IntensityDots extends StatelessWidget {
  const _IntensityDots({required this.level, required this.color});

  final int level;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 4; i++)
          Container(
            width: 5,
            height: 7.0 + i * 1.8,
            margin: const EdgeInsets.only(right: 2.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(2),
              color: i <= level ? color : Colors.white.withValues(alpha: 0.18),
            ),
          ),
      ],
    );
  }
}

class _SpinPromptBanner extends StatelessWidget {
  const _SpinPromptBanner({super.key, required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 4,
      ),
      decoration: BoxDecoration(
        color: const Color(0xCC1E1026),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: const Color(0x5CE9C982), width: 1.15),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.18),
              border: Border.all(color: accent.withValues(alpha: 0.62)),
            ),
            child: Icon(Icons.swipe_rounded, color: accent, size: 19),
          ),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Set the phone flat in the circle',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.warmCream,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Tap or flick the bottle, or smash SPIN below.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpinningStatusBanner extends StatelessWidget {
  const _SpinningStatusBanner({super.key, this.sweptPlayer});

  final Player? sweptPlayer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 5,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xD930122A), Color(0xD91F0E2B)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: AppColors.coral.withValues(alpha: 0.72),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.coral.withValues(alpha: 0.22),
            blurRadius: 16,
          ),
        ],
      ),
      child: Row(
        children: [
          if (sweptPlayer != null) ...[
            PlayerAvatar(
              nickname: sweptPlayer!.nickname,
              avatarIndex: sweptPlayer!.avatarIndex,
              size: 36,
              highlighted: true,
            ),
            const SizedBox(width: AppSpacing.sm + 2),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: sweptPlayer != null
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Who is it going to land on...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.warmCream.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (sweptPlayer != null)
                  Text(
                    sweptPlayer!.nickname.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.lime,
                      letterSpacing: 1.0,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
            decoration: BoxDecoration(
              color: AppColors.coral.withValues(alpha: 0.24),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              'LIVE',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.warmCream,
                fontSize: 9.5,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ],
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

    return Stack(
      clipBehavior: Clip.none,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: reducedMotion ? 1.0 : 0.88, end: 1.0),
          duration: AppMotion.effectiveDuration(context, AppMotion.reveal),
          curve: AppMotion.revealCurve,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: ArcadeSurface(
            accentColor: AppColors.lime,
            borderWidth: 2.2,
            glowAlpha: 0.36,
            gradientColors: const [
              Color(0xFF4B1E5E),
              Color(0xFF28123D),
              Color(0xFF150A22),
            ],
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md + 4,
              vertical: AppSpacing.md + 2,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.lime, width: 2.2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.lime.withValues(alpha: 0.56),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: PlayerAvatar(
                    nickname: player.nickname,
                    avatarIndex: player.avatarIndex,
                    size: 58,
                    highlighted: true,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StickerStamp(
                        label: 'THE BOTTLE HAS CHOSEN...',
                        backgroundColor: AppColors.lime,
                        fontSize: 9.6,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${player.nickname.toUpperCase()}!',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: AppColors.white,
                          fontSize: 27,
                          height: 1.08,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Three sealed fate cards are waiting.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFFEED39A),
                          fontWeight: FontWeight.w700,
                          fontSize: 11.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: CelebrationBurstOverlay(
            burstKey: key ?? player.id,
            particleCount: 20,
          ),
        ),
      ],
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
    final accent = accepted ? AppColors.lime : AppColors.electricPurple;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ArcadeSurface(
          accentColor: accent,
          borderWidth: 2.0,
          glowAlpha: accepted ? 0.28 : 0.16,
          gradientColors: accepted
              ? const [Color(0xFF3E1C54), Color(0xFF231138), Color(0xFF140921)]
              : const [Color(0xFF2B1C48), Color(0xFF1D1132), Color(0xFF130A22)],
          padding: const EdgeInsets.all(AppSpacing.lg + 2),
          child: Column(
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.16),
                  border: Border.all(color: accent, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.36),
                      blurRadius: 22,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: reaction != null
                    ? Icon(
                        groupReactionIcon(reaction),
                        size: 42,
                        color: groupReactionAccent(reaction),
                      )
                    : Icon(
                        accepted
                            ? Icons.emoji_events_rounded
                            : Icons.sentiment_satisfied_rounded,
                        size: 42,
                        color: accepted ? AppColors.lime : AppColors.warmCream,
                      ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (reaction != null) ...[
                StickerStamp(
                  label: 'RATED ${reaction.label}',
                  backgroundColor: AppColors.lime,
                ),
                const SizedBox(height: AppSpacing.sm),
              ] else ...[
                StickerStamp(
                  label: accepted ? 'DARE CLEARED' : 'ROUND PASSED',
                  backgroundColor: accepted
                      ? AppColors.lime
                      : AppColors.electricPurple,
                  textColor: accepted ? AppColors.obsidian : AppColors.white,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Text(
                accepted
                    ? 'Respect, ${record.player.nickname}!'
                    : 'Skipped with zero drama',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Text(
                accepted
                    ? 'Round ${record.roundNumber} in the books. Ready to spin for the next player?'
                    : '${record.player.nickname} passed on that one. Spin again to keep the night moving.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md + 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.54),
                  borderRadius: BorderRadius.circular(AppRadius.button + 4),
                  border: Border.all(
                    color: record.prompt.category.accent.withValues(
                      alpha: 0.42,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        PlayerAvatar(
                          nickname: record.player.nickname,
                          avatarIndex: record.player.avatarIndex,
                          size: 24,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            record.player.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.warmCream,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          record.prompt.category.label.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: record.prompt.category.accent,
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    Text(
                      record.prompt.text,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.warmCream.withValues(alpha: 0.86),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (accepted)
          Positioned.fill(
            child: CelebrationBurstOverlay(
              burstKey: 'dr-done-${record.roundNumber}',
              particleCount: 22,
            ),
          ),
      ],
    );
  }
}

class _DareSummaryView extends StatelessWidget {
  const _DareSummaryView({required this.engine});

  final DareRouletteEngine engine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topCount = engine.players.fold<int>(
      0,
      (best, p) => max(best, engine.acceptedByPlayer(p.id)),
    );
    final daredevils = topCount > 0
        ? engine.players
              .where((p) => engine.acceptedByPlayer(p.id) == topCount)
              .toList(growable: false)
        : const <Player>[];
    final rankedPlayers = List<Player>.of(engine.players)
      ..sort(
        (a, b) => engine
            .acceptedByPlayer(b.id)
            .compareTo(engine.acceptedByPlayer(a.id)),
      );
    final history = engine.history.reversed.toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArcadeSurface(
          accentColor: AppColors.coral,
          borderWidth: 2,
          glowAlpha: 0.30,
          radius: AppRadius.card + 6,
          gradientColors: const [
            Color(0xFF53173D),
            Color(0xFF7D214D),
            Color(0xFF250F34),
          ],
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StickerStamp(
                label: 'ROULETTE RECAP',
                backgroundColor: AppColors.lime,
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              Text(
                engine.acceptedCount > 0
                    ? 'The table has spoken.'
                    : 'Table closed cleanly.',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: AppColors.white,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _RecapCounterTile(
                      value: '${engine.acceptedCount}',
                      label: 'COMPLETED',
                      color: AppColors.lime,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Expanded(
                    child: _RecapCounterTile(
                      value: '${engine.completedRounds}',
                      label: 'SPINS',
                      color: AppColors.warmCream,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Expanded(
                    child: _RecapCounterTile(
                      value: '${engine.skippedCount}',
                      label: 'SKIPPED',
                      color: AppColors.coral,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                '${engine.acceptedCount} dare${engine.acceptedCount == 1 ? '' : 's'} completed · '
                '${engine.skippedCount} skipped with grace across '
                '${engine.completedRounds} spin${engine.completedRounds == 1 ? '' : 's'}.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.warmCream.withValues(alpha: 0.90),
                ),
              ),
              const SizedBox(height: AppSpacing.sm + 4),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final reaction in GroupReaction.values)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 4,
                        vertical: AppSpacing.xs + 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.obsidian.withValues(alpha: 0.58),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            groupReactionIcon(reaction),
                            size: 14,
                            color: groupReactionAccent(reaction),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${engine.reactionCount(reaction)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.warmCream,
                              fontFeatures: AppTextStyles.tabularFigures,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (daredevils.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          SharedTrophyCard(
            title: 'Daredevil of the Night',
            recipientNames: daredevils.map((p) => p.nickname).join(' & '),
            subtitle:
                'Completed $topCount dare${topCount == 1 ? '' : 's'} on stage',
            recipients: daredevils,
            accentColor: AppColors.lime,
            icon: Icons.local_fire_department_rounded,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        ArcadeSurface(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SCOREBOARD',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: const Color(0xFFE9C982),
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              for (final (index, player) in rankedPlayers.indexed) ...[
                if (index > 0) const Divider(height: AppSpacing.md + 4),
                Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Text(
                        '#${index + 1}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color:
                              topCount > 0 &&
                                  engine.acceptedByPlayer(player.id) == topCount
                              ? AppColors.lime
                              : theme.colorScheme.onSurfaceVariant,
                          fontFeatures: AppTextStyles.tabularFigures,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: PlayerChip(
                          player: player,
                          index: engine.players.indexOf(player),
                        ),
                      ),
                    ),
                    Text(
                      '${engine.acceptedByPlayer(player.id)} completed',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color:
                            topCount > 0 &&
                                engine.acceptedByPlayer(player.id) == topCount
                            ? AppColors.lime
                            : AppColors.warmCream,
                        fontFeatures: AppTextStyles.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (history.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ArcadeSurface(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ROUND LOG',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: const Color(0xFFE9C982),
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                for (final (idx, record) in history.indexed) ...[
                  if (idx > 0) const Divider(height: AppSpacing.md + 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: AppColors.obsidian.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: record.prompt.category.accent.withValues(
                              alpha: 0.55,
                            ),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${record.roundNumber}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.warmCream,
                            fontSize: 11,
                            fontFeatures: AppTextStyles.tabularFigures,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              record.player.nickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              record.prompt.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontSize: 11.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: record.accepted
                              ? AppColors.lime.withValues(alpha: 0.16)
                              : Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: record.accepted && record.reaction != null
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    groupReactionIcon(record.reaction!),
                                    size: 13,
                                    color: groupReactionAccent(
                                      record.reaction!,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    record.reaction!.label,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: groupReactionAccent(
                                        record.reaction!,
                                      ),
                                      fontSize: 9.2,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                record.accepted ? 'Done' : 'Skipped',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: record.accepted
                                      ? AppColors.lime
                                      : theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _RecapCounterTile extends StatelessWidget {
  const _RecapCounterTile({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 4),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.60),
        borderRadius: BorderRadius.circular(AppRadius.button + 2),
        border: Border.all(color: color.withValues(alpha: 0.34)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: color,
              fontFeatures: AppTextStyles.tabularFigures,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 9.5,
              color: AppColors.warmCream.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
