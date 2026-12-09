import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/companion/companion_models.dart';
import '../../../domain/models/party_mood.dart';
import '../../../domain/models/prompts.dart';
import '../../../domain/models/whos_that_models.dart';
import '../../gameplay/shared/countdown_timer_card.dart';
import '../../gameplay/shared/round_header.dart';
import '../../gameplay/shared/vote_option_tile.dart';
import '../../gameplay/shared/vote_tally_list.dart';
import '../../gameplay/shared/voting_progress_banner.dart';

/// Multi-phone synchronized view for *Who's That?*.
///
/// Each phone submits its own secret vote privately and sees only anonymous
/// progress until the reveal phase.
class CompanionWhosThatView extends StatefulWidget {
  const CompanionWhosThatView({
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
  State<CompanionWhosThatView> createState() => _CompanionWhosThatViewState();
}

class _CompanionWhosThatViewState extends State<CompanionWhosThatView> {
  String? _selectedCandidateId;

  @override
  void didUpdateWidget(covariant CompanionWhosThatView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state['phase'] != widget.state['phase'] ||
        oldWidget.state['currentRound'] != widget.state['currentRound']) {
      _selectedCandidateId = null;
    }
  }

  List<PlayerVoteTally> _parseTallies(List<dynamic> raw) {
    final result = <PlayerVoteTally>[];
    for (final entry in raw.cast<Map<String, dynamic>>()) {
      final player = widget.snapshot.playerById(entry['playerId'] as String);
      if (player != null) {
        result.add(
          PlayerVoteTally(
            player: player,
            votes: (entry['votes'] as num).toInt(),
          ),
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
    final currentRound = (widget.state['currentRound'] as num).toInt();
    final totalRounds = (widget.state['totalRounds'] as num).toInt();
    final prompt = widget.state['prompt'] as Map<String, dynamic>;
    final promptText = prompt['text'] as String;
    final promptMood = PartyMood.values.byName(prompt['mood'] as String);
    final isHost = widget.snapshot.isViewerHost;
    final lockedCount = (widget.state['lockedVoteCount'] as num).toInt();
    final totalVoters = (widget.state['totalVoters'] as num).toInt();
    final hasVoted = widget.state['hasViewerVoted'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (phase != 'gameOver') ...[
          RoundHeader(
            currentRound: currentRound,
            totalRounds: totalRounds,
            mood: promptMood,
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        if (phase == 'promptPreview') ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "WHO'S MOST LIKELY TO...",
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.lime,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(promptText, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    isHost
                        ? 'Everyone sees this prompt on their phone. Start private voting when ready.'
                        : 'Waiting for the host to open private voting...',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (isHost) ...[
                    const SizedBox(height: AppSpacing.lg),
                    TactilePress(
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('companion-wt-begin-voting'),
                          onPressed: () {
                            AppFeedbackScope.maybeRead(context)
                                ?.playButtonTap();
                            widget.onAction('beginVoting');
                          },
                          icon: const Icon(Icons.how_to_vote_rounded),
                          label: const Text('OPEN SECRET VOTING'),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () {
                          AppFeedbackScope.maybeRead(context)?.playSelect();
                          widget.onAction('skipPrompt');
                        },
                        icon: const Icon(Icons.skip_next_rounded, size: 18),
                        label: const Text('Skip prompt'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ] else if (phase == 'voting') ...[
          VotingProgressBanner(
            lockedCount: lockedCount,
            totalVoters: totalVoters,
            accentColor: AppColors.electricPurple,
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(promptText, style: theme.textTheme.titleMedium),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (hasVoted) ...[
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
                      'Your secret vote is locked!',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Waiting for everyone else ($lockedCount of $totalVoters locked).',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            for (final (index, player) in widget.snapshot.players.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: VoteOptionTile(
                  key: Key('companion-wt-option-${player.id}'),
                  player: player,
                  colorIndex: index,
                  selected: _selectedCandidateId == player.id,
                  onTap: () => setState(() => _selectedCandidateId = player.id),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            TactilePress(
              enabled: _selectedCandidateId != null,
              child: FilledButton.icon(
                key: const Key('companion-wt-lock-vote'),
                onPressed: _selectedCandidateId == null
                    ? null
                    : () {
                        AppFeedbackScope.maybeRead(context)?.playVoteLocked();
                        widget.onAction('submitVote', {
                          'candidateId': _selectedCandidateId,
                        });
                      },
                icon: const Icon(Icons.lock_rounded),
                label: const Text('LOCK SECRET VOTE'),
              ),
            ),
          ],
          if (isHost && lockedCount > 0) ...[
            const SizedBox(height: AppSpacing.md),
            TextButton(
              onPressed: () {
                AppFeedbackScope.maybeRead(context)?.playReveal();
                widget.onAction('revealResults');
              },
              child: const Text('Reveal now (host override)'),
            ),
          ],
        ] else if (phase == 'roundReveal' || phase == 'defense') ...[
          _buildRevealOrDefense(context, phase == 'defense'),
        ] else if (phase == 'gameOver') ...[
          _buildGameOver(context),
        ],
      ],
    );
  }

  Widget _buildRevealOrDefense(BuildContext context, bool isDefense) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final latest = widget.state['latestResult'] as Map<String, dynamic>;
    final winnerIds = (latest['winnerIds'] as List<dynamic>).cast<String>();
    final winners = [
      for (final id in winnerIds)
        if (widget.snapshot.playerById(id) != null)
          widget.snapshot.playerById(id)!,
    ];
    final names = winners.map((p) => p.nickname).join(' & ');
    final isTie = latest['isTie'] == true;
    final isUnanimous = latest['isUnanimous'] == true;
    final tallies = _parseTallies(latest['tallies'] as List<dynamic>);
    final reactionCounts =
        (latest['reactionCounts'] as Map<String, dynamic>? ?? {});
    final viewerReaction = widget.state['viewerReaction'] as String?;
    final isHost = widget.snapshot.isViewerHost;
    final canControlDefense =
        isHost || winnerIds.contains(widget.snapshot.viewerPlayerId);
    final currentRound = (widget.state['currentRound'] as num).toInt();
    final totalRounds = (widget.state['totalRounds'] as num).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isDefense) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  Text(
                    'DEFEND YOURSELF',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.coral,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '$names, care to explain yourself? 😂',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const CountdownTimerCard(durationSeconds: 15),
          if (canControlDefense) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => widget.onAction('finishDefense'),
              child: const Text('Back to vote totals'),
            ),
          ],
        ] else ...[
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.lime, width: 1.6),
            ),
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isUnanimous
                      ? 'THE GROUP HAS SPOKEN · UNANIMOUS'
                      : 'THE GROUP HAS SPOKEN...',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final w in winners)
                      PlayerAvatar(
                        nickname: w.nickname,
                        avatarIndex: w.avatarIndex,
                        size: 48,
                        highlighted: true,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  isTie
                      ? "IT'S A TIE: ${names.toUpperCase()}!"
                      : "IT'S ${names.toUpperCase()}!",
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.lime,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  latest['promptText'] as String,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          VoteTallyList(
            tallies: tallies,
            maxPossibleVotes: widget.snapshot.players.length,
            highlightedPlayerIds: winnerIds.toSet(),
          ),
          if (canControlDefense && winners.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () => widget.onAction('startDefense'),
              icon: const Icon(Icons.record_voice_over_rounded, size: 18),
              label: const Text('DEFEND YOURSELF (15s)'),
            ),
          ],
        ],
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  viewerReaction == null
                      ? 'REACT FROM YOUR PHONE'
                      : 'REACTION SENT',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final r in WhosThatReaction.values)
                      ChoiceChip(
                        selected: viewerReaction == r.name,
                        label: Text(
                          '${r.displayLabel}'
                          '${(reactionCounts[r.name] ?? 0) > 0 ? ' (${reactionCounts[r.name]})' : ''}',
                        ),
                        onSelected: viewerReaction == null
                            ? (_) {
                                AppFeedbackScope.maybeRead(context)
                                    ?.playSelect();
                                widget.onAction('submitReaction', {
                                  'reaction': r.name,
                                });
                              }
                            : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (isHost) ...[
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const Key('companion-wt-next-round'),
            onPressed: () {
              AppFeedbackScope.maybeRead(context)?.playButtonTap();
              widget.onAction('advanceRound');
            },
            child: Text(
              currentRound >= totalRounds ? 'SEE FINAL SUMMARY' : 'NEXT ROUND',
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildGameOver(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rounds = (widget.state['completedRounds'] as List<dynamic>? ?? []);
    final awards = (widget.state['awards'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final isHost = widget.snapshot.isViewerHost;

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
                  "THAT'S A WRAP",
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${rounds.length} rounds completed',
                  style: theme.textTheme.headlineSmall,
                ),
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
                  '${(award['recipientIds'] as List<dynamic>).map((id) => widget.snapshot.playerById(id as String)?.nickname ?? '').join(', ')} — ${award['subtitle']}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (isHost) ...[
          FilledButton.icon(
            onPressed: () => widget.onAction('playAgain'),
            icon: const Icon(Icons.replay_rounded),
            label: const Text('PLAY AGAIN'),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: widget.onBackToLobby,
            child: const Text('Back to room lobby'),
          ),
        ] else
          Text(
            'Waiting for the host to start another game or return to lobby...',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
