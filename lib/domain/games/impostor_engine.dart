import 'dart:math';

import '../models/impostor_models.dart';
import '../models/party_mood.dart';
import '../models/party_rules.dart';
import '../models/player.dart';
import '../models/prompts.dart';
import 'deck_queue.dart';

enum ImpostorPhase {
  roleHandoff,
  roleReveal,
  clueDiscussion,
  discussion,
  voteHandoff,
  voting,
  readyToReveal,
  accusationReveal,
  impostorGuess,
  roundResult,
}

enum ImpostorOutcome {
  crewCaughtImpostor,
  impostorGuessedWord,
  impostorEscaped,
}

/// Pure-Dart state machine for *The Impostor* (Pass the Phone).
///
/// Tuned for 3–8 players:
/// - Self-voting is disallowed so 3-player rounds cannot deadlock on self-votes.
/// - 3–4 player groups run two quick clue laps before discussion and voting;
///   5–8 player groups run one clue lap.
/// - If caught by a strict vote plurality, the impostor gets one multiple-choice
///   guess from 6 words (secret word + 5 decoys) to steal the round.
class ImpostorEngine {
  ImpostorEngine({
    required List<Player> players,
    required List<ImpostorPack> packs,
    required this.mood,
    Random? random,
  }) : assert(
         players.length >= PartyRules.minPlayers &&
             players.length <= PartyRules.maxPlayers,
       ),
       players = List.unmodifiable(players),
       _random = random ?? Random(),
       _deck = DeckQueue(items: packs, preferredMood: mood, random: random) {
    _dealRound(incrementRound: false);
  }

  final List<Player> players;
  final PartyMood mood;
  final Random _random;
  final DeckQueue<ImpostorPack> _deck;

  late ImpostorPack _currentPack;
  ImpostorPhase _phase = ImpostorPhase.roleHandoff;
  int _roundNumber = 1;
  int _impostorIndex = 0;
  int _startingSpeakerIndex = 0;
  int _dealIndex = 0;
  int _voterIndex = 0;

  final List<ImpostorClueTurn> _completedClueTurns = [];
  final Set<String> _votedPlayerIds = {};
  final Map<String, int> _voteCounts = {};
  final List<ImpostorRoundRecord> _roundHistory = [];

  List<PlayerVoteTally> _tallies = const [];
  List<Player> _accusedPlayers = const [];
  List<String> _wordChoices = const [];
  ImpostorOutcome? _outcome;
  String? _impostorGuessedWord;
  bool _wasTieVote = false;
  bool _wasCaughtByVote = false;
  ImpostorRoundRecord? _latestRecord;

  ImpostorPhase get phase => _phase;
  int get roundNumber => _roundNumber;
  String get category => _currentPack.category;
  int get dealIndex => _dealIndex;
  Player get currentDealPlayer => players[_dealIndex];
  Player get startingSpeaker => players[_startingSpeakerIndex];

  /// 3–4 player tuning: two short clue laps give enough signal before voting.
  int get recommendedClueLaps => players.length <= 4 ? 2 : 1;

  /// Clockwise speaking order rotated to start at [startingSpeaker].
  List<Player> get clueSpeakerOrder => List.unmodifiable([
    for (var i = 0; i < players.length; i++)
      players[(_startingSpeakerIndex + i) % players.length],
  ]);

  int get totalClueTurns => players.length * recommendedClueLaps;

  List<ImpostorClueTurn> get completedClueTurns =>
      List.unmodifiable(_completedClueTurns);

  bool get allCluesGiven => _completedClueTurns.length >= totalClueTurns;

  int get currentClueLap {
    if (allCluesGiven) return recommendedClueLaps;
    return (_completedClueTurns.length ~/ players.length) + 1;
  }

  /// Active speaker during [ImpostorPhase.clueDiscussion], or null once all
  /// scheduled clue turns have been completed.
  Player? get currentSpeaker {
    if (allCluesGiven) return null;
    final speakerOffset = _completedClueTurns.length % players.length;
    return clueSpeakerOrder[speakerOffset];
  }

  /// Players who have already spoken in the current clue lap.
  Set<String> get spokenPlayerIdsInCurrentLap {
    final lap = currentClueLap;
    return {
      for (final turn in _completedClueTurns)
        if (turn.lapNumber == lap) turn.player.id,
    };
  }

  /// Recommended discussion countdown in seconds, scaled lightly for group size.
  int get recommendedDiscussionSeconds => players.length <= 4 ? 45 : 60;

  int get voterIndex => _voterIndex;
  Player get currentVoter => players[_voterIndex];
  int get lockedVoteCount => _votedPlayerIds.length;
  bool get allVotesLocked => _votedPlayerIds.length == players.length;

  List<Player> get eligibleSuspects =>
      players.where((p) => p.id != currentVoter.id).toList(growable: false);

  /// Only valid during [ImpostorPhase.roleReveal].
  bool get isCurrentDealPlayerImpostor {
    if (_phase != ImpostorPhase.roleReveal) {
      throw StateError('Role is hidden outside roleReveal.');
    }
    return _dealIndex == _impostorIndex;
  }

  /// Secret word shown only to non-impostor players during [roleReveal], or to
  /// the whole room during [roundResult].
  String get visibleSecretWord {
    if (_phase == ImpostorPhase.roundResult) return _currentPack.secretWord;
    if (_phase == ImpostorPhase.roleReveal && _dealIndex != _impostorIndex) {
      return _currentPack.secretWord;
    }
    throw StateError('Secret word is concealed in $_phase.');
  }

  /// Contextual clue shown to the impostor during [roleReveal] (and summary).
  String get impostorHint {
    if (_phase == ImpostorPhase.roundResult ||
        (_phase == ImpostorPhase.roleReveal && _dealIndex == _impostorIndex)) {
      return _currentPack.hint;
    }
    throw StateError('Impostor hint is concealed in $_phase.');
  }

  /// Exposed only once the accusation verdict is revealed ([impostorGuess] /
  /// [roundResult]). Remains concealed during [accusationReveal] so the vote
  /// tally lands before identity reveal.
  Player get revealedImpostor {
    if (_phase != ImpostorPhase.impostorGuess &&
        _phase != ImpostorPhase.roundResult) {
      throw StateError('Impostor identity is concealed in $_phase.');
    }
    return players[_impostorIndex];
  }

  List<String> get wordChoices => _wordChoices;
  List<PlayerVoteTally> get tallies => _tallies;
  List<Player> get accusedPlayers => _accusedPlayers;
  ImpostorOutcome? get outcome => _outcome;
  String? get impostorGuessedWord => _impostorGuessedWord;
  bool get wasTieVote => _wasTieVote;
  bool get wasCaughtByVote => _wasCaughtByVote;
  ImpostorRoundRecord? get latestRecord => _latestRecord;
  List<ImpostorRoundRecord> get roundHistory =>
      List.unmodifiable(_roundHistory);

  void revealRole() {
    if (_phase != ImpostorPhase.roleHandoff) {
      throw StateError('Cannot reveal role from $_phase.');
    }
    _phase = ImpostorPhase.roleReveal;
  }

  void hideRoleAndAdvance() {
    if (_phase != ImpostorPhase.roleReveal) {
      throw StateError('Cannot hide role from $_phase.');
    }
    if (_dealIndex + 1 < players.length) {
      _dealIndex++;
      _phase = ImpostorPhase.roleHandoff;
    } else {
      _phase = ImpostorPhase.clueDiscussion;
    }
  }

  /// Records the active speaker's clue turn and advances to the next speaker.
  ///
  /// When the final scheduled clue turn completes, automatically transitions
  /// into [ImpostorPhase.discussion].
  ImpostorClueTurn recordClueTurn({String? note}) {
    if (_phase != ImpostorPhase.clueDiscussion) {
      throw StateError('Cannot record a clue turn from $_phase.');
    }
    final speaker = currentSpeaker;
    if (speaker == null) {
      throw StateError(
        'All clue turns for this round have already been given.',
      );
    }

    final cleaned = note?.trim();
    final boundedNote = (cleaned == null || cleaned.isEmpty)
        ? null
        : (cleaned.length > 60 ? cleaned.substring(0, 60) : cleaned);

    final turn = ImpostorClueTurn(
      player: speaker,
      lapNumber: currentClueLap,
      turnNumber: _completedClueTurns.length + 1,
      note: boundedNote,
    );
    _completedClueTurns.add(turn);

    if (allCluesGiven) {
      _phase = ImpostorPhase.discussion;
    }
    return turn;
  }

  /// Moves from clue turns into the dedicated interrogation/discussion screen.
  void startDiscussion() {
    if (_phase != ImpostorPhase.clueDiscussion) {
      throw StateError('Cannot start discussion from $_phase.');
    }
    _phase = ImpostorPhase.discussion;
  }

  /// Draws a fresh word pack and re-deals roles if a round needs a mulligan.
  void skipWordAndRedeal() {
    final canRedeal =
        _phase == ImpostorPhase.roleHandoff ||
        _phase == ImpostorPhase.roleReveal ||
        _phase == ImpostorPhase.clueDiscussion ||
        _phase == ImpostorPhase.discussion;
    if (!canRedeal) {
      throw StateError('Cannot skip word during $_phase.');
    }
    _dealRound(incrementRound: false);
  }

  void beginVoting() {
    if (_phase != ImpostorPhase.clueDiscussion &&
        _phase != ImpostorPhase.discussion) {
      throw StateError('Cannot begin voting from $_phase.');
    }
    _voterIndex = 0;
    _votedPlayerIds.clear();
    _voteCounts.clear();
    _phase = ImpostorPhase.voteHandoff;
  }

  void revealBallot() {
    if (_phase != ImpostorPhase.voteHandoff) {
      throw StateError('Cannot reveal ballot from $_phase.');
    }
    _phase = ImpostorPhase.voting;
  }

  void submitVote(String suspectPlayerId) {
    if (_phase != ImpostorPhase.voting) {
      throw StateError('Cannot submit vote from $_phase.');
    }
    final voter = currentVoter;
    if (_votedPlayerIds.contains(voter.id)) {
      throw StateError('${voter.nickname} has already locked a vote.');
    }
    if (suspectPlayerId == voter.id) {
      throw ArgumentError('Players cannot vote for themselves.');
    }
    if (!players.any((p) => p.id == suspectPlayerId)) {
      throw ArgumentError.value(suspectPlayerId, 'suspectPlayerId');
    }

    _votedPlayerIds.add(voter.id);
    _voteCounts[suspectPlayerId] = (_voteCounts[suspectPlayerId] ?? 0) + 1;

    if (_voterIndex + 1 < players.length) {
      _voterIndex++;
      _phase = ImpostorPhase.voteHandoff;
    } else {
      _phase = ImpostorPhase.readyToReveal;
    }
  }

  /// First reveal beat: computes aggregated vote totals and accused suspect(s)
  /// without yet revealing the impostor's identity or the secret word.
  void revealAccusation() {
    if (_phase != ImpostorPhase.readyToReveal) {
      throw StateError('Cannot reveal accusation from $_phase.');
    }
    if (!allVotesLocked) {
      throw StateError('Cannot reveal accusation before all votes are locked.');
    }

    final sorted = [
      for (final player in players)
        PlayerVoteTally(player: player, votes: _voteCounts[player.id] ?? 0),
    ]..sort((a, b) => b.votes.compareTo(a.votes));
    _tallies = List.unmodifiable(sorted);

    final topVotes = _tallies.first.votes;
    final topSuspects = _tallies
        .where((t) => t.votes == topVotes)
        .map((t) => t.player)
        .toList(growable: false);

    _accusedPlayers = List.unmodifiable(topSuspects);
    _wasTieVote = topSuspects.length > 1;
    final impostorPlayer = players[_impostorIndex];
    _wasCaughtByVote =
        !_wasTieVote && topSuspects.first.id == impostorPlayer.id;
    _phase = ImpostorPhase.accusationReveal;
  }

  /// Second reveal beat: reveals whether the accused player was The Impostor
  /// and transitions into either the 6-word [impostorGuess] or [roundResult].
  void proceedFromAccusation() {
    if (_phase != ImpostorPhase.accusationReveal) {
      throw StateError('Cannot proceed from accusation during $_phase.');
    }

    if (_wasCaughtByVote) {
      final options = <String>[
        _currentPack.secretWord,
        ..._currentPack.decoys.take(5),
      ]..shuffle(_random);
      _wordChoices = List.unmodifiable(options);
      _phase = ImpostorPhase.impostorGuess;
    } else {
      _outcome = ImpostorOutcome.impostorEscaped;
      _phase = ImpostorPhase.roundResult;
      _finalizeRoundRecord();
    }
  }

  /// One-step vote resolution (preserved for backward compatibility).
  void revealVoteOutcome() {
    if (_phase == ImpostorPhase.readyToReveal) {
      revealAccusation();
      proceedFromAccusation();
      return;
    }
    if (_phase == ImpostorPhase.accusationReveal) {
      proceedFromAccusation();
      return;
    }
    throw StateError('Cannot reveal vote outcome from $_phase.');
  }

  void submitImpostorGuess(String word) {
    if (_phase != ImpostorPhase.impostorGuess) {
      throw StateError('Cannot submit impostor guess from $_phase.');
    }
    if (!_wordChoices.contains(word)) {
      throw ArgumentError.value(word, 'word', 'Not in current word choices');
    }
    _impostorGuessedWord = word;
    _outcome = word == _currentPack.secretWord
        ? ImpostorOutcome.impostorGuessedWord
        : ImpostorOutcome.crewCaughtImpostor;
    _phase = ImpostorPhase.roundResult;
    _finalizeRoundRecord();
  }

  void skipImpostorGuess() {
    if (_phase != ImpostorPhase.impostorGuess) {
      throw StateError('Cannot skip impostor guess from $_phase.');
    }
    _impostorGuessedWord = null;
    _outcome = ImpostorOutcome.crewCaughtImpostor;
    _phase = ImpostorPhase.roundResult;
    _finalizeRoundRecord();
  }

  void startNextRound() {
    if (_phase != ImpostorPhase.roundResult) {
      throw StateError('Cannot start next round from $_phase.');
    }
    _dealRound(incrementRound: true);
  }

  void _finalizeRoundRecord() {
    final impostor = players[_impostorIndex];
    final didImpostorWin = _outcome != ImpostorOutcome.crewCaughtImpostor;
    final record = ImpostorRoundRecord(
      roundNumber: _roundNumber,
      category: _currentPack.category,
      secretWord: _currentPack.secretWord,
      impostorHint: _currentPack.hint,
      impostor: impostor,
      wasCaughtByVote: _wasCaughtByVote,
      wasTieVote: _wasTieVote,
      accusedPlayers: _accusedPlayers,
      guessedWord: _impostorGuessedWord,
      didImpostorWin: didImpostorWin,
      tallies: _tallies,
      clueTurns: List.unmodifiable(_completedClueTurns),
      awards: _buildRoundAwards(impostor),
    );
    _latestRecord = record;
    _roundHistory.add(record);
  }

  /// Derives playful awards strictly from actual recorded vote & outcome data.
  List<ImpostorAward> _buildRoundAwards(Player impostor) {
    final awards = <ImpostorAward>[];
    final impostorVotes = _voteCounts[impostor.id] ?? 0;
    final nonImpostors = players
        .where((p) => p.id != impostor.id)
        .toList(growable: false);

    if (_outcome == ImpostorOutcome.impostorEscaped && impostorVotes == 0) {
      awards.add(
        ImpostorAward(
          title: 'Master Manipulator',
          subtitle: 'Escaped without catching a single suspicion vote.',
          recipients: [impostor],
        ),
      );
    } else if (_outcome == ImpostorOutcome.impostorGuessedWord) {
      awards.add(
        ImpostorAward(
          title: 'Smoothest Bluff',
          subtitle: 'Caught in the vote and still nailed the secret word.',
          recipients: [impostor],
        ),
      );
    } else if (_outcome == ImpostorOutcome.impostorEscaped) {
      awards.add(
        ImpostorAward(
          title: 'Best Poker Face',
          subtitle: _wasTieVote
              ? 'Split the room and slipped away on a tie.'
              : 'Survived the vote and walked away undetected.',
          recipients: [impostor],
        ),
      );
    } else if (_outcome == ImpostorOutcome.crewCaughtImpostor &&
        impostorVotes == nonImpostors.length) {
      awards.add(
        ImpostorAward(
          title: 'Eagle-Eyed Crew',
          subtitle: 'Every crewmate locked onto The Impostor.',
          recipients: nonImpostors,
        ),
      );
    }

    // Highlight an innocent player who drew the highest non-impostor heat.
    final innocentTallies = _tallies
        .where((t) => t.player.id != impostor.id && t.votes > 0)
        .toList(growable: false);
    if (innocentTallies.isNotEmpty && !_wasCaughtByVote) {
      final topInnocentVotes = innocentTallies.first.votes;
      final mostSuspectedInnocents = innocentTallies
          .where((t) => t.votes == topInnocentVotes)
          .map((t) => t.player)
          .toList(growable: false);
      awards.add(
        ImpostorAward(
          title: 'Most Suspicious Clue',
          subtitle:
              'Totally innocent — still drew $topInnocentVotes '
              '${topInnocentVotes == 1 ? 'vote' : 'votes'}.',
          recipients: mostSuspectedInnocents,
        ),
      );
    }

    return List.unmodifiable(awards);
  }

  void _dealRound({required bool incrementRound}) {
    if (incrementRound) _roundNumber++;
    _currentPack = _deck.next();
    _impostorIndex = _random.nextInt(players.length);
    _startingSpeakerIndex = _random.nextInt(players.length);
    _dealIndex = 0;
    _voterIndex = 0;
    _completedClueTurns.clear();
    _votedPlayerIds.clear();
    _voteCounts.clear();
    _tallies = const [];
    _accusedPlayers = const [];
    _wordChoices = const [];
    _outcome = null;
    _impostorGuessedWord = null;
    _wasTieVote = false;
    _wasCaughtByVote = false;
    _latestRecord = null;
    _phase = ImpostorPhase.roleHandoff;
  }
}
