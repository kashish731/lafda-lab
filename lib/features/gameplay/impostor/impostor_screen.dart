import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../app/night_recap_scope.dart';
import '../../../app/party_session_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/arcade_button.dart';
import '../../../core/widgets/stage_backdrop.dart';
import '../../../data/local/game_deck_repository.dart';
import '../../../domain/games/impostor_engine.dart';
import '../../../domain/models/game_definition.dart';
import '../../../domain/models/night_recap.dart';
import '../shared/game_recap_actions.dart';
import '../shared/gameplay_scaffold.dart';
import 'widgets/accusation_reveal_view.dart';
import 'widgets/clue_round_view.dart';
import 'widgets/discussion_view.dart';
import 'widgets/final_guess_view.dart';
import 'widgets/impostor_recap_view.dart';
import 'widgets/noir_dossier_widgets.dart';
import 'widgets/noir_handoff_vault.dart';
import 'widgets/secret_role_reveal_view.dart';

class ImpostorScreen extends StatefulWidget {
  const ImpostorScreen({super.key, this.repository, this.random});

  final GameDeckRepository? repository;
  final Random? random;

  @override
  State<ImpostorScreen> createState() => _ImpostorScreenState();
}

class _ImpostorScreenState extends State<ImpostorScreen> {
  final ScrollController _scrollController = ScrollController();
  ImpostorEngine? _engine;
  Object? _loadError;
  String? _selectedSuspectId;
  int _redealNonce = 0;

  @override
  void initState() {
    super.initState();
    _loadGame();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _resetScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_scrollController.hasClients && _scrollController.offset > 0) {
        _scrollController.jumpTo(0);
      }
    });
  }

  void _transition(VoidCallback action) {
    setState(action);
    _resetScroll();
  }

  void _skipWordAndRedeal(ImpostorEngine engine) {
    AppFeedbackScope.maybeRead(context)?.playSelect();
    _transition(() {
      _selectedSuspectId = null;
      _redealNonce++;
      engine.skipWordAndRedeal();
    });
  }

  void _recordRoundIfFinished(ImpostorEngine engine) {
    if (engine.phase != ImpostorPhase.roundResult) return;
    final record = engine.latestRecord;
    if (record == null) return;
    AppFeedbackScope.maybeRead(context)?.playGameComplete();
    final topAward = record.awards.firstOrNull;
    final now = DateTime.now();
    // Spoiler-free summary: never persist secret words, hints, or the hidden
    // impostor identity into Night Recap storage.
    final headline = switch (engine.outcome) {
      ImpostorOutcome.crewCaughtImpostor => 'Crew closed the case!',
      ImpostorOutcome.impostorGuessedWord => 'Last-second steal win!',
      _ =>
        record.wasTieVote
            ? 'Split vote — impostor slipped away!'
            : 'Impostor slipped away!',
    };
    final voteWord = record.totalVotesCast == 1 ? 'vote' : 'votes';
    NightRecapScope.maybeRead(context)?.recordEntry(
      GameRecapEntry(
        id: 'imp-${now.millisecondsSinceEpoch}-r${record.roundNumber}',
        gameId: GameId.impostor,
        playedAt: now,
        playerNames: [for (final p in engine.players) p.nickname],
        roundsPlayed: 1,
        headline: headline,
        highlight:
            'Category: ${record.category} · ${record.totalVotesCast} anonymous $voteWord.',
        awardTitle: topAward?.title,
        awardRecipients: topAward == null
            ? const []
            : [for (final p in topAward.recipients) p.nickname],
      ),
    );
  }

  Future<void> _loadGame() async {
    setState(() => _loadError = null);
    try {
      final repo = widget.repository ?? GameDeckRepository.shared;
      final packs = await repo.loadImpostorPacks();
      if (!mounted) return;
      final session = PartySessionScope.read(context).session;
      setState(() {
        _engine = ImpostorEngine(
          players: session.roster.players,
          packs: packs,
          mood: session.mood,
          random: widget.random,
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return GameplayScaffold(
        title: 'The Impostor',
        stage: StageTheme.impostorLab,
        accentColor: AppColors.lime,
        confirmExit: false,
        body: AppErrorState(
          title: 'Could not load word packs',
          message: 'We hit a snag reading the offline word packs. Tap below to try again.',
          onRetry: _loadGame,
        ),
      );
    }

    final engine = _engine;
    if (engine == null) {
      return const GameplayScaffold(
        title: 'The Impostor',
        stage: StageTheme.impostorLab,
        accentColor: AppColors.lime,
        confirmExit: false,
        body: AppLoadingState(message: 'Dealing word packs...'),
      );
    }

    final isRoundResult = engine.phase == ImpostorPhase.roundResult;
    final showVotingProgress =
        engine.phase == ImpostorPhase.voteHandoff ||
        engine.phase == ImpostorPhase.voting ||
        engine.phase == ImpostorPhase.readyToReveal;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return GameplayScaffold(
      title: 'The Impostor',
      stage: StageTheme.impostorLab,
      accentColor: AppColors.lime,
      confirmExit: !isRoundResult,
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          AppSpacing.lg,
        ),
        children: [
          DossierCaseHeader(
            roundNumber: engine.roundNumber,
            mood: engine.mood,
            phase: engine.phase,
          ),
          const SizedBox(height: AppSpacing.md),
          if (showVotingProgress) ...[
            DossierBallotTracker(
              key: const Key('impostor-voting-progress'),
              lockedCount: engine.lockedVoteCount,
              totalVoters: engine.players.length,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AnimatedSwitcher(
            duration: AppMotion.effectiveDuration(context, AppMotion.standard),
            transitionBuilder: (child, animation) {
              if (reducedMotion) return child;
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position:
                      Tween<Offset>(
                        begin: const Offset(0, 0.025),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: animation,
                          curve: AppMotion.standardCurve,
                        ),
                      ),
                  child: child,
                ),
              );
            },
            child: switch (engine.phase) {
              ImpostorPhase.roleHandoff => NoirHandoffVault(
                key: ValueKey('deal-handoff-${engine.dealIndex}-$_redealNonce'),
                nextPlayer: engine.currentDealPlayer,
                stepNumber: engine.dealIndex + 1,
                totalSteps: engine.players.length,
                completedCount: engine.dealIndex,
                stampLabel: 'CLASSIFIED DOSSIER',
                slotPrefix: 'AGENT',
                sealedConfirmationText:
                    'Dossier #${engine.dealIndex} sealed & hidden',
                sealedBannerKey: const Key('role-sealed-confirmation'),
                subtitle: 'Check your secret role privately — keep the screen tilted away.',
                accentColor: AppColors.arcadeMint,
                buttonTone: ArcadeTone.lime,
                gradientColors: NoirPalette.crewCard,
                onReady: () => _transition(engine.revealRole),
              ),
              ImpostorPhase.roleReveal => SecretRoleRevealView(
                key: ValueKey('deal-reveal-${engine.dealIndex}-$_redealNonce'),
                player: engine.currentDealPlayer,
                isImpostor: engine.isCurrentDealPlayerImpostor,
                category: engine.category,
                secretOrHint: engine.isCurrentDealPlayerImpostor
                    ? engine.impostorHint
                    : engine.visibleSecretWord,
                onSkipWord: () => _skipWordAndRedeal(engine),
              ),
              ImpostorPhase.clueDiscussion => ClueRoundView(
                key: ValueKey('clue-round-${engine.roundNumber}-$_redealNonce'),
                category: engine.category,
                startingSpeaker: engine.startingSpeaker,
                speakerOrder: engine.clueSpeakerOrder,
                currentSpeaker: engine.currentSpeaker,
                currentLap: engine.currentClueLap,
                recommendedLaps: engine.recommendedClueLaps,
                totalTurns: engine.totalClueTurns,
                completedTurns: engine.completedClueTurns,
                spokenInCurrentLap: engine.spokenPlayerIdsInCurrentLap,
                onClueGiven: (note) {
                  setState(() => engine.recordClueTurn(note: note));
                  if (engine.phase == ImpostorPhase.discussion) {
                    _resetScroll();
                  }
                },
                onSkipToDiscussion: () {
                  AppFeedbackScope.maybeRead(context)?.playButtonTap();
                  _transition(engine.startDiscussion);
                },
                onSkipWord: () => _skipWordAndRedeal(engine),
              ),
              ImpostorPhase.discussion => DiscussionView(
                key: ValueKey('discussion-${engine.roundNumber}-$_redealNonce'),
                category: engine.category,
                players: engine.players,
                clueTurns: engine.completedClueTurns,
                durationSeconds: engine.recommendedDiscussionSeconds,
                onSkipWord: () => _skipWordAndRedeal(engine),
              ),
              ImpostorPhase.voteHandoff => NoirHandoffVault(
                key: ValueKey(
                  'vote-handoff-${engine.voterIndex}-$_redealNonce',
                ),
                nextPlayer: engine.currentVoter,
                stepNumber: engine.voterIndex + 1,
                totalSteps: engine.players.length,
                completedCount: engine.lockedVoteCount,
                stampLabel: 'SECRET BALLOT',
                slotPrefix: 'DETECTIVE',
                sealedConfirmationText:
                    'Ballot #${engine.lockedVoteCount} sealed & hidden',
                sealedBannerKey: const Key(
                  'suspect-ballot-sealed-confirmation',
                ),
                subtitle: 'Previous votes are hidden — pick who you think is bluffing.',
                accentColor: AppColors.coral,
                buttonTone: ArcadeTone.coral,
                gradientColors: NoirPalette.crimsonCard,
                onReady: () => _transition(() {
                  _selectedSuspectId = null;
                  engine.revealBallot();
                }),
              ),
              ImpostorPhase.voting => NoirMugshotVotingBooth(
                key: ValueKey(
                  'suspect-voting-${engine.voterIndex}-$_redealNonce',
                ),
                voter: engine.currentVoter,
                category: engine.category,
                allPlayers: engine.players,
                suspects: engine.eligibleSuspects,
                selectedSuspectId: _selectedSuspectId,
                onSelectSuspect: (id) =>
                    setState(() => _selectedSuspectId = id),
              ),
              ImpostorPhase.readyToReveal => NoirSealedVerdictCard(
                key: const ValueKey('votes-locked'),
                roundNumber: engine.roundNumber,
                totalVotes: engine.lockedVoteCount,
              ),
              ImpostorPhase.accusationReveal => AccusationRevealView(
                key: ValueKey('accusation-${engine.roundNumber}-$_redealNonce'),
                tallies: engine.tallies,
                accusedPlayers: engine.accusedPlayers,
                wasTieVote: engine.wasTieVote,
                playerCount: engine.players.length,
              ),
              ImpostorPhase.impostorGuess => FinalGuessView(
                key: ValueKey('impostor-guess-${engine.roundNumber}'),
                impostor: engine.revealedImpostor,
                category: engine.category,
                wordChoices: engine.wordChoices,
                onGuess: (word) {
                  _transition(() => engine.submitImpostorGuess(word));
                  _recordRoundIfFinished(engine);
                },
                onSkipGuess: () {
                  _transition(engine.skipImpostorGuess);
                  _recordRoundIfFinished(engine);
                },
              ),
              ImpostorPhase.roundResult => ImpostorRecapView(
                key: ValueKey('result-${engine.roundNumber}-$_redealNonce'),
                outcome: engine.outcome!,
                record: engine.latestRecord!,
                playerCount: engine.players.length,
              ),
            },
          ),
        ],
      ),
      bottomBar: _buildBottomBar(context, engine),
    );
  }

  Widget? _buildBottomBar(BuildContext context, ImpostorEngine engine) {
    final theme = Theme.of(context);
    final selectedName = _selectedSuspectId == null
        ? null
        : engine.players
              .where((p) => p.id == _selectedSuspectId)
              .firstOrNull
              ?.nickname;

    final child = switch (engine.phase) {
      ImpostorPhase.roleHandoff ||
      ImpostorPhase.voteHandoff ||
      ImpostorPhase.impostorGuess => null,
      ImpostorPhase.roleReveal => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 13,
                color: AppColors.mutedCream,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  engine.dealIndex + 1 < engine.players.length
                      ? 'Memorised it? Seal your dossier before passing.'
                      : 'Last agent — seal before everyone sees the board.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.mutedCream,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 3),
          ArcadeButton(
            buttonKey: const Key('hide-role-button'),
            label: engine.dealIndex + 1 < engine.players.length
                ? 'Hide & pass phone'
                : 'Hide & start clues',
            icon: Icons.visibility_off_rounded,
            tone: ArcadeTone.lime,
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playCardFlip();
              _transition(engine.hideRoleAndAdvance);
            },
          ),
        ],
      ),
      ImpostorPhase.clueDiscussion || ImpostorPhase.discussion => ArcadeButton(
        buttonKey: const Key('ready-to-vote-button'),
        label: 'Ready to vote',
        icon: Icons.how_to_vote_rounded,
        tone: ArcadeTone.coral,
        onPressed: () {
          AppFeedbackScope.maybeRead(context)?.playButtonTap();
          _transition(engine.beginVoting);
        },
      ),
      ImpostorPhase.voting => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selectedName != null
                    ? Icons.gps_fixed_rounded
                    : Icons.touch_app_rounded,
                size: 13,
                color: selectedName != null
                    ? AppColors.coral
                    : AppColors.subtleCream,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  selectedName != null
                      ? 'Accusing $selectedName — locked votes cannot be changed.'
                      : 'Choose one suspect from the lineup above.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selectedName != null
                        ? const Color(0xFFFFD4CB)
                        : AppColors.subtleCream,
                    fontSize: 10.5,
                    fontWeight: selectedName != null
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs + 3),
          ArcadeButton(
            buttonKey: const Key('lock-suspect-button'),
            label: 'Lock in suspect',
            icon: Icons.lock_rounded,
            tone: ArcadeTone.coral,
            onPressed: _selectedSuspectId == null
                ? null
                : () {
                    AppFeedbackScope.maybeRead(context)?.playVoteLocked();
                    _transition(() {
                      final suspect = _selectedSuspectId!;
                      _selectedSuspectId = null;
                      engine.submitVote(suspect);
                    });
                  },
          ),
        ],
      ),
      ImpostorPhase.readyToReveal => ArcadeButton(
        buttonKey: const Key('reveal-verdict-button'),
        label: 'Reveal the verdict',
        icon: Icons.search_rounded,
        tone: ArcadeTone.lime,
        height: 60,
        onPressed: () {
          AppFeedbackScope.maybeRead(context)?.playReveal();
          _transition(engine.revealAccusation);
        },
      ),
      ImpostorPhase.accusationReveal => ArcadeButton(
        buttonKey: const Key('unmask-impostor-button'),
        label: 'Unmask The Impostor',
        icon: Icons.theater_comedy_rounded,
        tone: ArcadeTone.coral,
        height: 60,
        onPressed: () {
          _transition(engine.proceedFromAccusation);
          if (engine.phase == ImpostorPhase.impostorGuess) {
            AppFeedbackScope.maybeRead(context)?.playReveal();
          } else {
            _recordRoundIfFinished(engine);
          }
        },
      ),
      ImpostorPhase.roundResult => GameRecapActions(
        playAgainKey: const Key('play-another-round-button'),
        playAgainLabel: 'Play another round',
        onPlayAgain: () => _transition(() {
          _selectedSuspectId = null;
          _redealNonce = 0;
          engine.startNextRound();
        }),
      ),
    };

    if (child == null) return null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        AppSpacing.md,
      ),
      child: child,
    );
  }
}
