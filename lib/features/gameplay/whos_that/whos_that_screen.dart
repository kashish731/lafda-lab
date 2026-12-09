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
import '../../../domain/games/whos_that_engine.dart';
import '../../../domain/models/game_definition.dart';
import '../../../domain/models/night_recap.dart';
import '../../../domain/models/player.dart';
import '../shared/game_recap_actions.dart';
import '../shared/gameplay_scaffold.dart';
import '../shared/pass_phone_curtain.dart';
import '../shared/round_header.dart';
import '../shared/vote_option_tile.dart';
import '../shared/voting_progress_banner.dart';
import 'widgets/player_defense_view.dart';
import 'widgets/question_presentation_card.dart';
import 'widgets/voting_reveal_view.dart';
import 'widgets/whos_that_summary_view.dart';

class WhosThatScreen extends StatefulWidget {
  const WhosThatScreen({
    super.key,
    this.repository,
    this.random,
    this.totalRounds = WhosThatEngine.defaultRounds,
  });

  final GameDeckRepository? repository;
  final Random? random;
  final int totalRounds;

  @override
  State<WhosThatScreen> createState() => _WhosThatScreenState();
}

class _WhosThatScreenState extends State<WhosThatScreen> {
  final ScrollController _scrollController = ScrollController();
  WhosThatEngine? _engine;
  Object? _loadError;
  String? _selectedCandidateId;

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

  Future<void> _loadGame() async {
    setState(() => _loadError = null);
    try {
      final repo = widget.repository ?? GameDeckRepository.shared;
      final prompts = await repo.loadWhosThatPrompts();
      if (!mounted) return;
      final session = PartySessionScope.read(context).session;
      setState(() {
        _engine = WhosThatEngine(
          players: session.roster.players,
          prompts: prompts,
          mood: session.mood,
          totalRounds: widget.totalRounds,
          random: widget.random,
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error);
    }
  }

  void _advanceAndMaybeRecord(WhosThatEngine engine) {
    _transition(engine.advanceAfterReveal);
    if (engine.phase == WhosThatPhase.gameOver) {
      AppFeedbackScope.maybeRead(context)?.playGameComplete();
      final summary = engine.buildSummary();
      final topAward = summary.awards.firstOrNull;
      final now = DateTime.now();
      NightRecapScope.maybeRead(context)?.recordEntry(
        GameRecapEntry(
          id: 'wt-${now.millisecondsSinceEpoch}-${summary.completedRounds}',
          gameId: GameId.whosThat,
          playedAt: now,
          playerNames: [for (final p in engine.players) p.nickname],
          roundsPlayed: summary.completedRounds,
          headline:
              '${summary.completedRounds} rounds · ${summary.totalVotesCast} secret votes',
          highlight: topAward != null
              ? '${topAward.title}: ${topAward.recipients.map((p) => p.nickname).join(', ')}'
              : 'Everyone survived the hot seat.',
          awardTitle: topAward?.title,
          awardRecipients: topAward == null
              ? const []
              : [for (final p in topAward.recipients) p.nickname],
        ),
      );
    }
  }

  void _lockCurrentVote(WhosThatEngine engine) {
    final choice = _selectedCandidateId;
    if (choice == null || engine.phase != WhosThatPhase.voting) return;
    AppFeedbackScope.maybeRead(context)?.playVoteLocked();
    _transition(() {
      _selectedCandidateId = null;
      engine.submitVote(choice);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return GameplayScaffold(
        title: "Who's That?",
        confirmExit: false,
        body: AppErrorState(
          title: 'Could not load prompts',
          message: 'We hit a snag reading the offline prompt deck. Tap below to try again.',
          onRetry: _loadGame,
        ),
      );
    }

    final engine = _engine;
    if (engine == null) {
      return const GameplayScaffold(
        title: "Who's That?",
        confirmExit: false,
        body: AppLoadingState(message: 'Loading prompts...'),
      );
    }

    final isGameOver = engine.phase == WhosThatPhase.gameOver;
    final showVotingProgress =
        engine.phase == WhosThatPhase.handoff ||
        engine.phase == WhosThatPhase.voting ||
        engine.phase == WhosThatPhase.readyToReveal;

    return GameplayScaffold(
      title: "Who's That?",
      accentColor: AppColors.electricPurple,
      confirmExit: !isGameOver,
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          AppSpacing.lg,
        ),
        children: [
          if (!isGameOver) ...[
            RoundHeader(
              currentRound: engine.currentRound,
              totalRounds: engine.totalRounds,
              mood: engine.mood,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (showVotingProgress) ...[
            VotingProgressBanner(
              lockedCount: engine.lockedVoteCount,
              totalVoters: engine.players.length,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AnimatedSwitcher(
            duration: AppMotion.effectiveDuration(context, AppMotion.standard),
            child: switch (engine.phase) {
              WhosThatPhase.promptPreview => QuestionPresentationCard(
                key: ValueKey('prompt-${engine.currentPrompt.id}'),
                prompt: engine.currentPrompt,
                roundNumber: engine.currentRound,
                onSkip: () {
                  AppFeedbackScope.maybeRead(context)?.playSelect();
                  setState(engine.skipPrompt);
                },
              ),
              WhosThatPhase.handoff => PassPhoneCurtain(
                key: ValueKey(
                  'handoff-r${engine.currentRound}-v${engine.voterIndex}',
                ),
                nextPlayer: engine.currentVoter,
                subtitle:
                    'Voter ${engine.voterIndex + 1} of ${engine.players.length}. '
                    'Previous votes are hidden — keep your pick private.',
                onReady: () => _transition(() {
                  _selectedCandidateId = null;
                  engine.revealBallot();
                }),
              ),
              WhosThatPhase.voting => _VotingView(
                key: ValueKey(
                  'voting-r${engine.currentRound}-v${engine.voterIndex}',
                ),
                voter: engine.currentVoter,
                promptText: engine.currentPrompt.text,
                players: engine.players,
                selectedCandidateId: _selectedCandidateId,
                onSelectCandidate: (id) =>
                    setState(() => _selectedCandidateId = id),
              ),
              WhosThatPhase.readyToReveal => const _ReadyToRevealCard(
                key: ValueKey('ready-reveal'),
              ),
              WhosThatPhase.roundReveal => VotingRevealView(
                key: ValueKey('reveal-${engine.currentRound}'),
                result: engine.latestRoundResult!,
                playerCount: engine.players.length,
                canStartDefense: engine.canStartDefense,
                onStartDefense: () => _transition(engine.startDefense),
                onSelectReaction: (reaction) {
                  if (!engine.canReactThisRound) return;
                  setState(() => engine.submitReaction(reaction));
                },
              ),
              WhosThatPhase.defense => PlayerDefenseView(
                key: ValueKey('defense-${engine.currentRound}'),
                result: engine.latestRoundResult!,
                onSelectReaction: (reaction) {
                  if (!engine.canReactThisRound) return;
                  setState(() => engine.submitReaction(reaction));
                },
              ),
              WhosThatPhase.gameOver => WhosThatSummaryView(
                key: const ValueKey('game-over'),
                summary: engine.buildSummary(),
                playerCount: engine.players.length,
              ),
            },
          ),
        ],
      ),
      bottomBar: _buildBottomAction(context, engine),
    );
  }

  Widget? _buildBottomAction(BuildContext context, WhosThatEngine engine) {
    final child = switch (engine.phase) {
      WhosThatPhase.handoff => null,
      WhosThatPhase.promptPreview => TactilePress(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('start-voting-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playButtonTap();
              _transition(engine.beginVoting);
            },
            icon: const Icon(Icons.how_to_vote_rounded),
            label: const Text('Start secret voting'),
          ),
        ),
      ),
      WhosThatPhase.voting => TactilePress(
        enabled: _selectedCandidateId != null,
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('lock-vote-button'),
            onPressed: _selectedCandidateId == null
                ? null
                : () => _lockCurrentVote(engine),
            icon: const Icon(Icons.lock_rounded),
            label: const Text('Lock in secret vote'),
          ),
        ),
      ),
      WhosThatPhase.readyToReveal => TactilePress(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const Key('reveal-votes-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playReveal();
              _transition(engine.revealResults);
            },
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('Reveal votes'),
          ),
        ),
      ),
      WhosThatPhase.roundReveal => TactilePress(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('next-round-whos-that-button'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playButtonTap();
              _advanceAndMaybeRecord(engine);
            },
            child: Text(
              engine.currentRound >= engine.totalRounds
                  ? 'See final summary'
                  : 'Next round',
            ),
          ),
        ),
      ),
      WhosThatPhase.defense => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TactilePress(
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('next-round-after-defense-button'),
                onPressed: () {
                  AppFeedbackScope.maybeRead(context)?.playButtonTap();
                  _advanceAndMaybeRecord(engine);
                },
                child: Text(
                  engine.currentRound >= engine.totalRounds
                      ? 'See final summary'
                      : 'Next round',
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () {
                AppFeedbackScope.maybeRead(context)?.playButtonTap();
                _transition(engine.finishDefense);
              },
              child: const Text('Back to vote totals'),
            ),
          ),
        ],
      ),
      WhosThatPhase.gameOver => GameRecapActions(
        playAgainLabel: 'Play again',
        onPlayAgain: () => _transition(engine.playAgain),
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

class _VotingView extends StatelessWidget {
  const _VotingView({
    super.key,
    required this.voter,
    required this.promptText,
    required this.players,
    required this.selectedCandidateId,
    required this.onSelectCandidate,
  });

  final Player voter;
  final String promptText;
  final List<Player> players;
  final String? selectedCandidateId;
  final ValueChanged<String> onSelectCandidate;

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
                Text(promptText, style: theme.textTheme.titleMedium),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final (index, candidate) in players.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: VoteOptionTile(
              key: Key('vote-option-${candidate.id}'),
              player: candidate,
              colorIndex: index,
              selected: selectedCandidateId == candidate.id,
              onTap: () => onSelectCandidate(candidate.id),
            ),
          ),
      ],
    );
  }
}

class _ReadyToRevealCard extends StatelessWidget {
  const _ReadyToRevealCard({super.key});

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
                color: AppColors.coral.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.celebration_rounded,
                size: 34,
                color: AppColors.coral,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'THE GROUP HAS SPOKEN...',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.lime,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'All votes are locked in',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Set the phone down where everyone can see. Individual ballots '
              'stay secret — only totals are revealed.',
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
