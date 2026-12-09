import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../app/night_recap_scope.dart';
import '../../../app/party_session_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../data/local/game_deck_repository.dart';
import '../../../domain/games/impostor_engine.dart';
import '../../../domain/models/game_definition.dart';
import '../../../domain/models/night_recap.dart';
import '../../../domain/models/party_mood.dart';
import '../../../domain/models/player.dart';
import '../shared/game_recap_actions.dart';
import '../shared/gameplay_scaffold.dart';
import '../shared/pass_phone_curtain.dart';
import '../shared/vote_option_tile.dart';
import '../shared/voting_progress_banner.dart';
import 'widgets/accusation_reveal_view.dart';
import 'widgets/clue_round_view.dart';
import 'widgets/discussion_view.dart';
import 'widgets/final_guess_view.dart';
import 'widgets/impostor_recap_view.dart';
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
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.jumpTo(0);
    }
  }

  void _transition(VoidCallback action) {
    setState(action);
    _resetScroll();
  }

  void _recordRoundIfFinished(ImpostorEngine engine) {
    if (engine.phase != ImpostorPhase.roundResult) return;
    final record = engine.latestRecord;
    if (record == null) return;
    final topAward = record.awards.firstOrNull;
    final now = DateTime.now();
    final headline = switch (engine.outcome) {
      ImpostorOutcome.crewCaughtImpostor =>
        'Crew caught ${record.impostor.nickname}!',
      ImpostorOutcome.impostorGuessedWord =>
        '${record.impostor.nickname} stole the win!',
      _ => '${record.impostor.nickname} escaped!',
    };
    NightRecapScope.maybeRead(context)?.recordEntry(
      GameRecapEntry(
        id: 'imp-${now.millisecondsSinceEpoch}-r${record.roundNumber}',
        gameId: GameId.impostor,
        playedAt: now,
        playerNames: [for (final p in engine.players) p.nickname],
        roundsPlayed: 1,
        headline: headline,
        highlight: 'Secret word: ${record.secretWord} (${record.category}).',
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
        confirmExit: false,
        body: AppLoadingState(message: 'Dealing word packs...'),
      );
    }

    final isRoundResult = engine.phase == ImpostorPhase.roundResult;
    final showVotingProgress =
        engine.phase == ImpostorPhase.voteHandoff ||
        engine.phase == ImpostorPhase.voting ||
        engine.phase == ImpostorPhase.readyToReveal;

    return GameplayScaffold(
      title: 'The Impostor',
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
          _ImpostorTopBar(roundNumber: engine.roundNumber, mood: engine.mood),
          const SizedBox(height: AppSpacing.md),
          if (showVotingProgress) ...[
            VotingProgressBanner(
              key: const Key('impostor-voting-progress'),
              lockedCount: engine.lockedVoteCount,
              totalVoters: engine.players.length,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AnimatedSwitcher(
            duration: AppMotion.effectiveDuration(context, AppMotion.standard),
            child: switch (engine.phase) {
              ImpostorPhase.roleHandoff => PassPhoneCurtain(
                key: ValueKey('deal-handoff-${engine.dealIndex}'),
                nextPlayer: engine.currentDealPlayer,
                subtitle:
                    'Player ${engine.dealIndex + 1} of ${engine.players.length}. '
                    'Check your secret role privately — keep the screen tilted away.',
                onReady: () => _transition(engine.revealRole),
              ),
              ImpostorPhase.roleReveal => SecretRoleRevealView(
                key: ValueKey('deal-reveal-${engine.dealIndex}'),
                player: engine.currentDealPlayer,
                isImpostor: engine.isCurrentDealPlayerImpostor,
                category: engine.category,
                secretOrHint: engine.isCurrentDealPlayerImpostor
                    ? engine.impostorHint
                    : engine.visibleSecretWord,
                onSkipWord: () {
                  AppFeedbackScope.maybeRead(context)?.playSelect();
                  _transition(engine.skipWordAndRedeal);
                },
              ),
              ImpostorPhase.clueDiscussion => ClueRoundView(
                key: ValueKey('clue-round-${engine.roundNumber}'),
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
                onSkipWord: () {
                  AppFeedbackScope.maybeRead(context)?.playSelect();
                  _transition(engine.skipWordAndRedeal);
                },
              ),
              ImpostorPhase.discussion => DiscussionView(
                key: ValueKey('discussion-${engine.roundNumber}'),
                category: engine.category,
                players: engine.players,
                clueTurns: engine.completedClueTurns,
                durationSeconds: engine.recommendedDiscussionSeconds,
                onSkipWord: () {
                  AppFeedbackScope.maybeRead(context)?.playSelect();
                  _transition(engine.skipWordAndRedeal);
                },
              ),
              ImpostorPhase.voteHandoff => PassPhoneCurtain(
                key: ValueKey('vote-handoff-${engine.voterIndex}'),
                nextPlayer: engine.currentVoter,
                subtitle:
                    'Voter ${engine.voterIndex + 1} of ${engine.players.length}. '
                    'Previous votes are hidden — pick who you think is bluffing.',
                onReady: () => _transition(() {
                  _selectedSuspectId = null;
                  engine.revealBallot();
                }),
              ),
              ImpostorPhase.voting => _SuspectVotingView(
                key: ValueKey('suspect-voting-${engine.voterIndex}'),
                voter: engine.currentVoter,
                category: engine.category,
                allPlayers: engine.players,
                suspects: engine.eligibleSuspects,
                selectedSuspectId: _selectedSuspectId,
                onSelectSuspect: (id) =>
                    setState(() => _selectedSuspectId = id),
              ),
              ImpostorPhase.readyToReveal => const _VotesLockedCard(
                key: ValueKey('votes-locked'),
              ),
              ImpostorPhase.accusationReveal => AccusationRevealView(
                key: ValueKey('accusation-${engine.roundNumber}'),
                tallies: engine.tallies,
                accusedPlayers: engine.accusedPlayers,
                wasTieVote: engine.wasTieVote,
                playerCount: engine.players.length,
              ),
              ImpostorPhase.impostorGuess => FinalGuessView(
                key: const ValueKey('impostor-guess'),
                impostor: engine.revealedImpostor,
                category: engine.category,
                wordChoices: engine.wordChoices,
                onGuess: (word) {
                  AppFeedbackScope.maybeRead(context)?.playReveal();
                  _transition(() => engine.submitImpostorGuess(word));
                  _recordRoundIfFinished(engine);
                },
                onSkipGuess: () {
                  AppFeedbackScope.maybeRead(context)?.playButtonTap();
                  _transition(engine.skipImpostorGuess);
                  _recordRoundIfFinished(engine);
                },
              ),
              ImpostorPhase.roundResult => ImpostorRecapView(
                key: ValueKey('result-${engine.roundNumber}'),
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
    final child = switch (engine.phase) {
      ImpostorPhase.roleHandoff ||
      ImpostorPhase.voteHandoff ||
      ImpostorPhase.impostorGuess => null,
      ImpostorPhase.roleReveal => TactilePress(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('hide-role-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playButtonTap();
              _transition(engine.hideRoleAndAdvance);
            },
            icon: const Icon(Icons.visibility_off_rounded),
            label: Text(
              engine.dealIndex + 1 < engine.players.length
                  ? 'Hide & pass phone'
                  : 'Hide & start clues',
            ),
          ),
        ),
      ),
      ImpostorPhase.clueDiscussion || ImpostorPhase.discussion => TactilePress(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('ready-to-vote-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playButtonTap();
              _transition(engine.beginVoting);
            },
            icon: const Icon(Icons.how_to_vote_rounded),
            label: const Text('Ready to vote'),
          ),
        ),
      ),
      ImpostorPhase.voting => TactilePress(
        enabled: _selectedSuspectId != null,
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('lock-suspect-button'),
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
            icon: const Icon(Icons.lock_rounded),
            label: const Text('Lock in suspect'),
          ),
        ),
      ),
      ImpostorPhase.readyToReveal => TactilePress(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('reveal-verdict-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playReveal();
              _transition(engine.revealAccusation);
            },
            icon: const Icon(Icons.search_rounded),
            label: const Text('Reveal the verdict'),
          ),
        ),
      ),
      ImpostorPhase.accusationReveal => TactilePress(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('unmask-impostor-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playReveal();
              _transition(engine.proceedFromAccusation);
              _recordRoundIfFinished(engine);
            },
            icon: const Icon(Icons.theater_comedy_rounded),
            label: const Text('Unmask The Impostor'),
          ),
        ),
      ),
      ImpostorPhase.roundResult => GameRecapActions(
        playAgainKey: const Key('play-another-round-button'),
        playAgainLabel: 'Play another round',
        onPlayAgain: () => _transition(engine.startNextRound),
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

class _ImpostorTopBar extends StatelessWidget {
  const _ImpostorTopBar({required this.roundNumber, required this.mood});

  final int roundNumber;
  final PartyMood mood;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text('Round $roundNumber', style: theme.textTheme.titleMedium),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm + 2,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              '${mood.label} vibe',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SuspectVotingView extends StatelessWidget {
  const _SuspectVotingView({
    super.key,
    required this.voter,
    required this.category,
    required this.allPlayers,
    required this.suspects,
    required this.selectedSuspectId,
    required this.onSelectSuspect,
  });

  final Player voter;
  final String category;
  final List<Player> allPlayers;
  final List<Player> suspects;
  final String? selectedSuspectId;
  final ValueChanged<String> onSelectSuspect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${voter.nickname}'s secret vote",
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.tertiary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Who is bluffing about "$category"?',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'You cannot vote for yourself. Individual votes stay secret.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final suspect in suspects)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: VoteOptionTile(
              key: Key('suspect-option-${suspect.id}'),
              player: suspect,
              colorIndex: allPlayers.indexOf(suspect),
              selected: selectedSuspectId == suspect.id,
              onTap: () => onSelectSuspect(suspect.id),
            ),
          ),
      ],
    );
  }
}

class _VotesLockedCard extends StatelessWidget {
  const _VotesLockedCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.lime.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.theater_comedy_rounded,
                size: 34,
                color: AppColors.lime,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'All votes are locked in',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Gather round the screen to see who the room suspects.',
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
