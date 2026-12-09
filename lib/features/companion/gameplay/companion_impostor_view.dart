import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/companion/companion_models.dart';
import '../../../domain/models/prompts.dart';
import '../../gameplay/impostor/widgets/final_guess_view.dart';
import '../../gameplay/impostor/widgets/secret_role_reveal_view.dart';
import '../../gameplay/shared/countdown_timer_card.dart';
import '../../gameplay/shared/vote_option_tile.dart';
import '../../gameplay/shared/vote_tally_list.dart';
import '../../gameplay/shared/voting_progress_banner.dart';

/// Multi-phone synchronized view for *The Impostor*.
///
/// Each phone receives ONLY its own private role (secret word for crewmates,
/// contextual hint for the impostor) straight over its private WebSocket — no
/// passing the phone required.
class CompanionImpostorView extends StatefulWidget {
  const CompanionImpostorView({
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
  State<CompanionImpostorView> createState() => _CompanionImpostorViewState();
}

class _CompanionImpostorViewState extends State<CompanionImpostorView> {
  final TextEditingController _clueController = TextEditingController();
  String? _selectedSuspectId;
  bool _peekRole = false;

  @override
  void didUpdateWidget(covariant CompanionImpostorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state['phase'] != widget.state['phase'] ||
        oldWidget.state['roundNumber'] != widget.state['roundNumber']) {
      _selectedSuspectId = null;
      _peekRole = false;
    }
  }

  @override
  void dispose() {
    _clueController.dispose();
    super.dispose();
  }

  List<PlayerVoteTally> _parseTallies(List<dynamic> raw) {
    final result = <PlayerVoteTally>[];
    for (final entry in raw.cast<Map<String, dynamic>>()) {
      final p = widget.snapshot.playerById(entry['playerId'] as String);
      if (p != null) {
        result.add(
          PlayerVoteTally(player: p, votes: (entry['votes'] as num).toInt()),
        );
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final phase = widget.state['phase'] as String;
    final roundNumber = (widget.state['roundNumber'] as num).toInt();
    final category = widget.state['category'] as String;
    final privateRole = widget.state['privateRole'] as Map<String, dynamic>;
    final isImpostor = privateRole['isImpostor'] == true;
    final secretOrHint = isImpostor
        ? privateRole['hint'] as String
        : privateRole['secretWord'] as String;
    final viewer = widget.snapshot.viewerMember!.player;
    final isHost = widget.snapshot.isViewerHost;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Round $roundNumber · $category',
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (phase == 'clueRound' || phase == 'discussion')
              TextButton.icon(
                onPressed: () => setState(() => _peekRole = !_peekRole),
                icon: Icon(
                  _peekRole
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  size: 16,
                ),
                label: Text(_peekRole ? 'Hide role' : 'Peek role'),
              ),
          ],
        ),
        if (_peekRole && (phase == 'clueRound' || phase == 'discussion')) ...[
          const SizedBox(height: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.button),
              border: Border.all(
                color: isImpostor ? AppColors.coral : AppColors.lime,
              ),
            ),
            child: Text(
              isImpostor
                  ? 'IMPOSTOR · Hint: $secretOrHint'
                  : 'SECRET WORD · ⚡ $secretOrHint',
              style: theme.textTheme.titleMedium,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),

        if (phase == 'roleReveal') ...[
          SecretRoleRevealView(
            player: viewer,
            isImpostor: isImpostor,
            category: category,
            secretOrHint: secretOrHint,
            onSkipWord: isHost
                ? () => widget.onAction('skipWordAndRedeal')
                : () {},
          ),
          const SizedBox(height: AppSpacing.md),
          if (widget.state['hasViewerConfirmedRole'] == true)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  'Role memorised! Waiting for everyone (${(widget.state['readyPlayerIds'] as List<dynamic>).length}/${widget.snapshot.players.length} ready)...',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            TactilePress(
              child: FilledButton.icon(
                key: const Key('companion-imp-role-ready'),
                onPressed: () {
                  AppFeedbackScope.maybeRead(context)?.playSelect();
                  widget.onAction('confirmRoleReady');
                },
                icon: const Icon(Icons.check_rounded),
                label: const Text("GOT IT · I'M READY"),
              ),
            ),
          if (isHost) ...[
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () => widget.onAction('startClues'),
              child: const Text('Start clues now (host)'),
            ),
          ],
        ] else if (phase == 'clueRound') ...[
          _buildClueRound(context, isHost),
        ] else if (phase == 'discussion') ...[
          _buildDiscussion(context, isHost),
        ] else if (phase == 'voting') ...[
          _buildVoting(context, category, isHost),
        ] else if (phase == 'accusationReveal') ...[
          _buildAccusationReveal(context, isHost),
        ] else if (phase == 'impostorGuess') ...[
          _buildFinalGuess(context, category, isHost),
        ] else if (phase == 'roundResult') ...[
          _buildResult(context, isHost),
        ],
      ],
    );
  }

  Widget _buildClueRound(BuildContext context, bool isHost) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currentSpeakerId = widget.state['currentSpeakerId'] as String?;
    final currentSpeaker = currentSpeakerId == null
        ? null
        : widget.snapshot.playerById(currentSpeakerId);
    final isMyTurn = currentSpeakerId == widget.snapshot.viewerPlayerId;
    final canSubmitClue = isMyTurn || isHost;
    final currentLap = (widget.state['currentLap'] as num).toInt();
    final recommendedLaps = (widget.state['recommendedLaps'] as num).toInt();
    final turns = (widget.state['clueTurns'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final totalTurns = (widget.state['totalClueTurns'] as num).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'CLUE ROUND · LAP $currentLap OF $recommendedLaps (${turns.length}/$totalTurns)',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (currentSpeaker != null) ...[
                  Row(
                    children: [
                      PlayerAvatar(
                        nickname: currentSpeaker.nickname,
                        avatarIndex: currentSpeaker.avatarIndex,
                        size: 46,
                        highlighted: true,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isMyTurn ? 'YOUR TURN TO SPEAK!' : 'SPEAKING NOW',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.electricPurple,
                              ),
                            ),
                            Text(
                              currentSpeaker.nickname,
                              style: theme.textTheme.headlineSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (canSubmitClue) ...[
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _clueController,
                      maxLength: 60,
                      decoration: const InputDecoration(
                        labelText: 'Optional clue note',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton.icon(
                      key: const Key('companion-imp-clue-given'),
                      onPressed: () {
                        final note = _clueController.text.trim();
                        _clueController.clear();
                        AppFeedbackScope.maybeRead(context)?.playSelect();
                        widget.onAction('recordClueTurn', {
                          if (note.isNotEmpty) 'note': note,
                        });
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('CLUE GIVEN'),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        if (turns.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _buildClueHistory(context, turns),
        ],
        if (isHost) ...[
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: () => widget.onAction('beginVoting'),
            child: const Text('Jump straight to voting (host)'),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              'Give short clues out loud — never say the exact word.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDiscussion(BuildContext context, bool isHost) {
    final theme = Theme.of(context);
    final turns = (widget.state['clueTurns'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final seconds = (widget.state['discussionSeconds'] as num).toInt();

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
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        CountdownTimerCard(durationSeconds: seconds),
        if (turns.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _buildClueHistory(context, turns),
        ],
        if (isHost) ...[
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            key: const Key('companion-imp-begin-voting'),
            onPressed: () => widget.onAction('beginVoting'),
            icon: const Icon(Icons.how_to_vote_rounded),
            label: const Text('OPEN SUSPECT VOTING'),
          ),
        ],
      ],
    );
  }

  Widget _buildClueHistory(
    BuildContext context,
    List<Map<String, dynamic>> turns,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('CLUE HISTORY', style: theme.textTheme.labelSmall),
            const SizedBox(height: AppSpacing.sm),
            for (final t in turns)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  '${widget.snapshot.playerById(t['playerId'] as String)?.nickname ?? 'Player'} '
                  '(Lap ${t['lapNumber']}): ${t['note'] ?? 'Spoken clue'}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoting(BuildContext context, String category, bool isHost) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locked = (widget.state['lockedVoteCount'] as num).toInt();
    final total = (widget.state['totalVoters'] as num).toInt();
    final hasVoted = widget.state['hasViewerVoted'] == true;
    final eligible = widget.snapshot.players
        .where((p) => p.id != widget.snapshot.viewerPlayerId)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VotingProgressBanner(lockedCount: locked, totalVoters: total),
        const SizedBox(height: AppSpacing.md),
        if (hasVoted)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    size: 36,
                    color: AppColors.lime,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Suspect vote locked!',
                    style: theme.textTheme.titleLarge,
                  ),
                  Text(
                    'Waiting for everyone ($locked of $total locked)...',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          Text(
            'Who is bluffing about "$category"? (No self-voting)',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          for (final suspect in eligible)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: VoteOptionTile(
                key: Key('companion-imp-suspect-${suspect.id}'),
                player: suspect,
                colorIndex: widget.snapshot.players.indexOf(suspect),
                selected: _selectedSuspectId == suspect.id,
                onTap: () => setState(() => _selectedSuspectId = suspect.id),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.icon(
            key: const Key('companion-imp-lock-vote'),
            onPressed: _selectedSuspectId == null
                ? null
                : () {
                    AppFeedbackScope.maybeRead(context)?.playVoteLocked();
                    widget.onAction('submitVote', {
                      'suspectId': _selectedSuspectId,
                    });
                  },
            icon: const Icon(Icons.lock_rounded),
            label: const Text('LOCK IN SUSPECT'),
          ),
        ],
        if (isHost && locked > 0) ...[
          const SizedBox(height: AppSpacing.md),
          TextButton(
            onPressed: () => widget.onAction('revealAccusation'),
            child: const Text('Reveal verdict now (host override)'),
          ),
        ],
      ],
    );
  }

  Widget _buildAccusationReveal(BuildContext context, bool isHost) {
    final theme = Theme.of(context);
    final tallies = _parseTallies(widget.state['tallies'] as List<dynamic>);
    final accusedIds = (widget.state['accusedPlayerIds'] as List<dynamic>)
        .cast<String>();
    final names = accusedIds
        .map((id) => widget.snapshot.playerById(id)?.nickname ?? '')
        .join(' & ');
    final wasTie = widget.state['wasTieVote'] == true;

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
                  'THE GROUP HAS MADE ITS DECISION.',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.coral,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  wasTie
                      ? 'SPLIT VOTE: ${names.toUpperCase()}'
                      : 'MOST SUSPECTED: ${names.toUpperCase()}!',
                  style: theme.textTheme.headlineSmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        VoteTallyList(
          tallies: tallies,
          maxPossibleVotes: widget.snapshot.players.length,
          highlightedPlayerIds: accusedIds.toSet(),
        ),
        if (isHost) ...[
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            key: const Key('companion-imp-unmask'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playReveal();
              widget.onAction('proceedFromAccusation');
            },
            icon: const Icon(Icons.theater_comedy_rounded),
            label: const Text('UNMASK THE IMPOSTOR'),
          ),
        ],
      ],
    );
  }

  Widget _buildFinalGuess(BuildContext context, String category, bool isHost) {
    final theme = Theme.of(context);
    final impostorId = widget.state['revealedImpostorId'] as String;
    final impostor = widget.snapshot.playerById(impostorId)!;
    final choices = (widget.state['wordChoices'] as List<dynamic>)
        .cast<String>();
    final canGuess = impostorId == widget.snapshot.viewerPlayerId || isHost;

    if (!canGuess) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Text(
                'CAUGHT IN 4K.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.coral,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${impostor.nickname.toUpperCase()} WAS THE IMPOSTOR!',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${impostor.nickname} is making their last-chance 6-word guess...',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return FinalGuessView(
      impostor: impostor,
      category: category,
      wordChoices: choices,
      onGuess: (word) => widget.onAction('submitImpostorGuess', {'word': word}),
      onSkipGuess: () => widget.onAction('skipImpostorGuess'),
    );
  }

  Widget _buildResult(BuildContext context, bool isHost) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final outcome = widget.state['outcome'] as String;
    final impostorId = widget.state['revealedImpostorId'] as String;
    final impostor = widget.snapshot.playerById(impostorId)!;
    final secretWord = widget.state['secretWord'] as String;
    final tallies = _parseTallies(widget.state['tallies'] as List<dynamic>);
    final awards = (widget.state['awards'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();

    final headline = switch (outcome) {
      'crewCaughtImpostor' => 'Crew wins!',
      'impostorGuessedWord' => '${impostor.nickname} stole the win!',
      _ => '${impostor.nickname} escaped!',
    };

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
                  headline,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: outcome == 'crewCaughtImpostor'
                        ? AppColors.lime
                        : AppColors.coral,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('The Impostor: ${impostor.nickname}'),
                Text('Secret word: ⚡ $secretWord'),
              ],
            ),
          ),
        ),
        if (awards.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          for (final award in awards)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.workspace_premium_rounded,
                  color: AppColors.lime,
                ),
                title: Text(award['title'] as String),
                subtitle: Text(
                  award['subtitle'] as String,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.md),
        VoteTallyList(
          tallies: tallies,
          maxPossibleVotes: widget.snapshot.players.length,
          highlightedPlayerIds: {impostorId},
        ),
        const SizedBox(height: AppSpacing.lg),
        if (isHost) ...[
          FilledButton.icon(
            onPressed: () => widget.onAction('startNextRound'),
            icon: const Icon(Icons.replay_rounded),
            label: const Text('PLAY ANOTHER ROUND'),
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
