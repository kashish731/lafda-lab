import 'dart:math';

import '../models/party_mood.dart';
import '../models/party_rules.dart';
import '../models/player.dart';
import '../models/prompts.dart';
import '../models/whos_that_models.dart';
import 'deck_queue.dart';

export '../models/whos_that_models.dart';

/// Complete round lifecycle for *Who's That?* (Pass the Phone).
enum WhosThatPhase {
  promptPreview,
  handoff,
  voting,
  readyToReveal,
  roundReveal,
  defense,
  gameOver,
}

/// Pure-Dart state machine for *Who's That?* (Pass the Phone).
///
/// Privacy & fairness invariants:
/// - Stores ONLY aggregated vote counts per target player (`_roundVotes`) and
///   a set of voter IDs who have already locked a ballot (`_votedPlayerIds`).
///   Individual voter-to-candidate mappings are never stored or exposed.
/// - Duplicate votes by the same voter in the same round are rejected.
/// - Results cannot be revealed until every player has locked a vote.
/// - Optional defence and optional group reaction can each be triggered at
///   most once per round.
class WhosThatEngine {
  WhosThatEngine({
    required List<Player> players,
    required List<WhosThatPrompt> prompts,
    required this.mood,
    this.totalRounds = defaultRounds,
    Random? random,
  }) : assert(
         players.length >= PartyRules.minPlayers &&
             players.length <= PartyRules.maxPlayers,
       ),
       assert(totalRounds >= 1),
       players = List.unmodifiable(players),
       _deck = DeckQueue(items: prompts, preferredMood: mood, random: random) {
    _startNewGame();
  }

  static const int defaultRounds = 5;

  final List<Player> players;
  final PartyMood mood;
  final int totalRounds;
  final DeckQueue<WhosThatPrompt> _deck;

  late WhosThatPrompt _currentPrompt;
  WhosThatPhase _phase = WhosThatPhase.promptPreview;
  int _currentRound = 1;
  int _voterIndex = 0;
  final Set<String> _votedPlayerIds = {};
  final Map<String, int> _roundVotes = {};
  final Map<String, int> _lifetimeVotes = {};
  final List<WhosThatRoundResult> _history = [];

  WhosThatPhase get phase => _phase;
  int get currentRound => _currentRound;
  WhosThatPrompt get currentPrompt => _currentPrompt;
  int get voterIndex => _voterIndex;
  Player get currentVoter => players[_voterIndex];

  /// How many players have locked a private vote in the current round.
  int get lockedVoteCount => _votedPlayerIds.length;

  /// True once all players in the roster have locked their ballot this round.
  bool get allVotesLocked => _votedPlayerIds.length == players.length;

  List<WhosThatRoundResult> get history => List.unmodifiable(_history);

  WhosThatRoundResult? get latestRoundResult =>
      _history.isEmpty ? null : _history.last;

  bool get canStartDefense =>
      _phase == WhosThatPhase.roundReveal &&
      latestRoundResult != null &&
      latestRoundResult!.winners.isNotEmpty &&
      !latestRoundResult!.defenseUsed;

  bool get canReactThisRound =>
      (_phase == WhosThatPhase.roundReveal ||
          _phase == WhosThatPhase.defense) &&
      latestRoundResult != null &&
      latestRoundResult!.reaction == null;

  List<PlayerVoteTally> get totalStandings => _sortedTallies(_lifetimeVotes);

  /// Swaps the current prompt without advancing the round counter.
  void skipPrompt() {
    if (_phase != WhosThatPhase.promptPreview) {
      throw StateError('Prompts can only be skipped before voting starts.');
    }
    _currentPrompt = _deck.next();
  }

  void beginVoting() {
    if (_phase != WhosThatPhase.promptPreview) {
      throw StateError('Cannot begin voting from $_phase.');
    }
    _voterIndex = 0;
    _votedPlayerIds.clear();
    _roundVotes.clear();
    _phase = WhosThatPhase.handoff;
  }

  void revealBallot() {
    if (_phase != WhosThatPhase.handoff) {
      throw StateError('Cannot reveal ballot from $_phase.');
    }
    _phase = WhosThatPhase.voting;
  }

  void submitVote(String targetPlayerId) {
    if (_phase != WhosThatPhase.voting) {
      throw StateError('Cannot submit vote from $_phase.');
    }
    if (!players.any((p) => p.id == targetPlayerId)) {
      throw ArgumentError.value(targetPlayerId, 'targetPlayerId', 'Unknown id');
    }
    final voterId = currentVoter.id;
    if (_votedPlayerIds.contains(voterId)) {
      throw StateError('Voter $voterId has already locked a vote this round.');
    }

    _votedPlayerIds.add(voterId);
    _roundVotes[targetPlayerId] = (_roundVotes[targetPlayerId] ?? 0) + 1;

    if (_voterIndex + 1 < players.length) {
      _voterIndex++;
      _phase = WhosThatPhase.handoff;
    } else {
      _phase = WhosThatPhase.readyToReveal;
    }
  }

  void revealResults() {
    if (_phase != WhosThatPhase.readyToReveal || !allVotesLocked) {
      throw StateError('Cannot reveal results from $_phase.');
    }

    for (final entry in _roundVotes.entries) {
      _lifetimeVotes[entry.key] =
          (_lifetimeVotes[entry.key] ?? 0) + entry.value;
    }

    final tallies = _sortedTallies(_roundVotes);
    final topVotes = tallies.first.votes;
    final winners = topVotes == 0
        ? const <Player>[]
        : tallies
              .where((t) => t.votes == topVotes)
              .map((t) => t.player)
              .toList(growable: false);
    final isUnanimous = winners.length == 1 && topVotes == players.length;

    _history.add(
      WhosThatRoundResult(
        roundNumber: _currentRound,
        prompt: _currentPrompt,
        tallies: tallies,
        winners: winners,
        isUnanimous: isUnanimous,
      ),
    );
    _phase = WhosThatPhase.roundReveal;
  }

  /// Opens the optional short verbal defence phase for the revealed winner(s).
  void startDefense() {
    if (!canStartDefense) {
      throw StateError('Cannot start defence from $_phase.');
    }
    _history[_history.length - 1] = latestRoundResult!.copyWith(
      defenseUsed: true,
    );
    _phase = WhosThatPhase.defense;
  }

  /// Finishes the optional defence phase and returns to the reveal screen.
  void finishDefense() {
    if (_phase != WhosThatPhase.defense) {
      throw StateError('Cannot finish defence from $_phase.');
    }
    _phase = WhosThatPhase.roundReveal;
  }

  /// Records a single lightweight group reaction for the current round.
  void submitReaction(WhosThatReaction reaction) {
    if (!canReactThisRound) {
      throw StateError('Cannot submit reaction from $_phase.');
    }
    _history[_history.length - 1] = latestRoundResult!.copyWith(
      reaction: reaction,
    );
  }

  /// Records the group's playful verdict on the spotlighted player's defence.
  void submitDefenseVerdict(WhosThatDefenseVerdict verdict) {
    if (_phase != WhosThatPhase.defense || latestRoundResult == null) {
      throw StateError('Cannot submit defence verdict from $_phase.');
    }
    _history[_history.length - 1] = latestRoundResult!.copyWith(
      defenseVerdict: verdict,
    );
  }

  /// Advances from [roundReveal] or [defense] to the next round or [gameOver].
  void advanceAfterReveal() {
    if (_phase != WhosThatPhase.roundReveal &&
        _phase != WhosThatPhase.defense) {
      throw StateError('Cannot advance round from $_phase.');
    }

    if (_currentRound >= totalRounds) {
      _phase = WhosThatPhase.gameOver;
    } else {
      _currentRound++;
      _currentPrompt = _deck.next();
      _votedPlayerIds.clear();
      _roundVotes.clear();
      _voterIndex = 0;
      _phase = WhosThatPhase.promptPreview;
    }
  }

  /// Computes data-backed summary statistics and playful awards strictly from
  /// the stored round history (never fabricated or randomly assigned).
  WhosThatGameSummary buildSummary() {
    final standings = totalStandings;
    final totalVotesCast = standings.fold<int>(0, (sum, t) => sum + t.votes);
    final tiedRounds = _history.where((r) => r.isTie).length;
    final unanimousRounds = _history.where((r) => r.isUnanimous).length;
    final awards = <WhosThatAward>[];

    if (totalVotesCast > 0) {
      // 1. Main Character: highest total votes across the set.
      final maxVotes = standings.first.votes;
      final topVoted = standings
          .where((t) => t.votes == maxVotes)
          .map((t) => t.player)
          .toList(growable: false);
      awards.add(
        WhosThatAward(
          title: 'Main Character',
          subtitle:
              'Topped the night with $maxVotes vote${maxVotes == 1 ? '' : 's'} overall',
          recipients: topVoted,
        ),
      );

      // 2. Most Exposed: topped the most individual rounds (when >= 2 rounds).
      final roundWins = <String, int>{for (final p in players) p.id: 0};
      for (final round in _history) {
        for (final winner in round.winners) {
          roundWins[winner.id] = (roundWins[winner.id] ?? 0) + 1;
        }
      }
      final maxWins = roundWins.values.fold<int>(0, max);
      if (maxWins >= 2) {
        final mostExposed = players
            .where((p) => roundWins[p.id] == maxWins)
            .toList(growable: false);
        awards.add(
          WhosThatAward(
            title: 'Most Exposed',
            subtitle:
                'Picked by the room in $maxWins of ${_history.length} rounds',
            recipients: mostExposed,
          ),
        );
      }

      // 3. Certified Innocent: fewest total votes (only when distinct from top).
      final minVotes = standings.last.votes;
      if (minVotes < maxVotes) {
        final innocent = standings
            .where((t) => t.votes == minVotes)
            .map((t) => t.player)
            .toList(growable: false);
        awards.add(
          WhosThatAward(
            title: 'Certified Innocent',
            subtitle: minVotes == 0
                ? 'Zero votes all game — somehow stayed off the radar'
                : 'Only $minVotes vote${minVotes == 1 ? '' : 's'} all game',
            recipients: innocent,
          ),
        );
      }

      // 4. Walking Plot Twist: appeared in the most tied rounds (if any ties occurred).
      if (tiedRounds > 0) {
        final tieCounts = <String, int>{for (final p in players) p.id: 0};
        for (final round in _history.where((r) => r.isTie)) {
          for (final winner in round.winners) {
            tieCounts[winner.id] = (tieCounts[winner.id] ?? 0) + 1;
          }
        }
        final maxTies = tieCounts.values.fold<int>(0, max);
        if (maxTies > 0) {
          final plotTwists = players
              .where((p) => tieCounts[p.id] == maxTies)
              .toList(growable: false);
          awards.add(
            WhosThatAward(
              title: 'Walking Plot Twist',
              subtitle:
                  'Split the room in $maxTies tied round${maxTies == 1 ? '' : 's'}',
              recipients: plotTwists,
            ),
          );
        }
      }
    }

    return WhosThatGameSummary(
      completedRounds: _history.length,
      totalVotesCast: totalVotesCast,
      tiedRounds: tiedRounds,
      unanimousRounds: unanimousRounds,
      standings: standings,
      awards: List.unmodifiable(awards),
      history: history,
    );
  }

  void playAgain() => _startNewGame();

  void _startNewGame() {
    _currentRound = 1;
    _voterIndex = 0;
    _votedPlayerIds.clear();
    _roundVotes.clear();
    _lifetimeVotes.clear();
    _history.clear();
    _currentPrompt = _deck.next();
    _phase = WhosThatPhase.promptPreview;
  }

  List<PlayerVoteTally> _sortedTallies(Map<String, int> counts) {
    final list = [
      for (final player in players)
        PlayerVoteTally(player: player, votes: counts[player.id] ?? 0),
    ];
    list.sort((a, b) => b.votes.compareTo(a.votes));
    return List.unmodifiable(list);
  }
}
