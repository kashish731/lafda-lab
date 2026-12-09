import 'dart:math';

import '../games/bottle_spin_math.dart';
import '../games/deck_queue.dart';
import '../models/dare_category.dart';
import '../models/game_definition.dart';
import '../models/group_reaction.dart';
import '../models/party_mood.dart';
import '../models/party_rules.dart';
import '../models/player.dart';
import '../models/prompts.dart';
import '../models/whos_that_models.dart';

/// Error thrown when a companion client sends an unauthorized or invalid game
/// action. Surfaced back to the caller as a clean user-facing error message.
class CompanionActionError implements Exception {
  const CompanionActionError(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'CompanionActionError($code): $message';
}

/// Abstract host-authoritative multi-device game session.
///
/// Every implementation MUST produce a strictly privacy-filtered JSON snapshot
/// in [projectForPlayer] so no phone ever receives secret roles, words, or
/// ballots belonging to other players.
abstract class CompanionGameSession {
  GameId get gameId;

  void handleAction({
    required String actorPlayerId,
    required bool actorIsHost,
    required String action,
    required Map<String, dynamic> payload,
  });

  Map<String, dynamic> projectForPlayer(String viewerPlayerId);
}

/// Factory creating the appropriate host-authoritative companion game session.
abstract final class CompanionGameCoordinator {
  static CompanionGameSession create({
    required GameId gameId,
    required List<Player> players,
    required PartyMood mood,
    required DareCategory dareCategory,
    required List<WhosThatPrompt> whosThatPrompts,
    required List<DarePrompt> darePrompts,
    required List<ImpostorPack> impostorPacks,
    int whosThatTotalRounds = 5,
    Random? random,
  }) {
    if (players.length < PartyRules.minPlayers ||
        players.length > PartyRules.maxPlayers) {
      throw const CompanionActionError(
        'invalid_player_count',
        'You need 3–8 players in the room to start.',
      );
    }
    return switch (gameId) {
      GameId.whosThat => CompanionWhosThatSession(
        players: players,
        prompts: whosThatPrompts,
        mood: mood,
        totalRounds: whosThatTotalRounds,
        random: random,
      ),
      GameId.dareRoulette => CompanionDareRouletteSession(
        players: players,
        dares: darePrompts,
        initialCategory: dareCategory,
        random: random,
      ),
      GameId.impostor => CompanionImpostorSession(
        players: players,
        packs: impostorPacks,
        mood: mood,
        random: random,
      ),
    };
  }
}

// =============================================================================
// 1. WHO'S THAT? (Simultaneous Private Voting)
// =============================================================================

class CompanionWhosThatSession implements CompanionGameSession {
  CompanionWhosThatSession({
    required List<Player> players,
    required List<WhosThatPrompt> prompts,
    required this.mood,
    this.totalRounds = 5,
    Random? random,
  }) : players = List.unmodifiable(players),
       _deck = DeckQueue(items: prompts, preferredMood: mood, random: random) {
    _currentPrompt = _deck.next();
  }

  @override
  GameId get gameId => GameId.whosThat;

  final List<Player> players;
  final PartyMood mood;
  final int totalRounds;
  final DeckQueue<WhosThatPrompt> _deck;

  String _phase = 'promptPreview';
  int _currentRound = 1;
  late WhosThatPrompt _currentPrompt;

  // Concealed ballots: tracks WHO has voted separately from candidate totals
  // so individual voter-to-candidate mappings are never stored or broadcast.
  final Set<String> _votedPlayerIds = {};
  final Map<String, int> _voteCounts = {};
  final Map<String, String> _roundReactionsByPlayer = {};
  final List<Map<String, dynamic>> _completedRounds = [];
  Map<String, dynamic>? _latestResult;

  @override
  void handleAction({
    required String actorPlayerId,
    required bool actorIsHost,
    required String action,
    required Map<String, dynamic> payload,
  }) {
    switch (action) {
      case 'skipPrompt':
        _requireHost(actorIsHost);
        _requirePhase('promptPreview');
        _currentPrompt = _deck.next();
      case 'beginVoting':
        _requireHost(actorIsHost);
        _requirePhase('promptPreview');
        _votedPlayerIds.clear();
        _voteCounts.clear();
        _roundReactionsByPlayer.clear();
        _phase = 'voting';
      case 'submitVote':
        _requirePhase('voting');
        final candidateId = payload['candidateId'];
        if (candidateId is! String ||
            !players.any((p) => p.id == candidateId)) {
          throw const CompanionActionError(
            'invalid_candidate',
            'Pick a valid player from the room.',
          );
        }
        if (_votedPlayerIds.contains(actorPlayerId)) {
          throw const CompanionActionError(
            'duplicate_vote',
            'Your secret vote is already locked in.',
          );
        }
        _votedPlayerIds.add(actorPlayerId);
        _voteCounts[candidateId] = (_voteCounts[candidateId] ?? 0) + 1;
        if (_votedPlayerIds.length >= players.length) {
          _revealCurrentRound();
        }
      case 'revealResults':
        _requireHost(actorIsHost);
        _requirePhase('voting');
        if (_votedPlayerIds.isEmpty) {
          throw const CompanionActionError(
            'no_votes',
            'Wait for at least one vote before revealing.',
          );
        }
        _revealCurrentRound();
      case 'startDefense':
        _requirePhase('roundReveal');
        final winners = (_latestResult?['winnerIds'] as List<dynamic>? ?? []);
        if (!actorIsHost && !winners.contains(actorPlayerId)) {
          throw const CompanionActionError(
            'not_allowed',
            'Only the host or chosen player can open Defend Yourself.',
          );
        }
        _phase = 'defense';
      case 'finishDefense':
        _requirePhase('defense');
        final winners = (_latestResult?['winnerIds'] as List<dynamic>? ?? []);
        if (!actorIsHost && !winners.contains(actorPlayerId)) {
          throw const CompanionActionError(
            'not_allowed',
            'Only the host or chosen player can close Defend Yourself.',
          );
        }
        _phase = 'roundReveal';
      case 'submitReaction':
        if (_phase != 'roundReveal' && _phase != 'defense') {
          throw const CompanionActionError(
            'invalid_phase',
            'Reactions are only open during the reveal.',
          );
        }
        final reactionName = payload['reaction'];
        if (reactionName is! String ||
            !WhosThatReaction.values.any((r) => r.name == reactionName)) {
          throw const CompanionActionError(
            'invalid_reaction',
            'Unsupported reaction.',
          );
        }
        if (_roundReactionsByPlayer.containsKey(actorPlayerId)) {
          throw const CompanionActionError(
            'duplicate_reaction',
            'You already reacted to this round.',
          );
        }
        _roundReactionsByPlayer[actorPlayerId] = reactionName;
        _syncLatestReactionCounts();
      case 'advanceRound':
        _requireHost(actorIsHost);
        if (_phase != 'roundReveal' && _phase != 'defense') {
          throw const CompanionActionError(
            'invalid_phase',
            'Reveal the current round before advancing.',
          );
        }
        if (_currentRound >= totalRounds) {
          _phase = 'gameOver';
        } else {
          _currentRound++;
          _currentPrompt = _deck.next();
          _votedPlayerIds.clear();
          _voteCounts.clear();
          _roundReactionsByPlayer.clear();
          _latestResult = null;
          _phase = 'promptPreview';
        }
      case 'playAgain':
        _requireHost(actorIsHost);
        _requirePhase('gameOver');
        _currentRound = 1;
        _completedRounds.clear();
        _votedPlayerIds.clear();
        _voteCounts.clear();
        _roundReactionsByPlayer.clear();
        _latestResult = null;
        _currentPrompt = _deck.next();
        _phase = 'promptPreview';
      default:
        throw CompanionActionError('unknown_action', 'Unknown action: $action');
    }
  }

  void _revealCurrentRound() {
    final tallies = [
      for (final p in players)
        {'playerId': p.id, 'votes': _voteCounts[p.id] ?? 0},
    ]..sort((a, b) => (b['votes'] as int).compareTo(a['votes'] as int));

    final topVotes = tallies.first['votes'] as int;
    final winnerIds = topVotes > 0
        ? [
            for (final t in tallies)
              if (t['votes'] == topVotes) t['playerId'] as String,
          ]
        : <String>[];
    final isTie = winnerIds.length > 1;
    final totalVotes = _votedPlayerIds.length;
    final isUnanimous =
        !isTie && winnerIds.length == 1 && topVotes == totalVotes;

    final result = <String, dynamic>{
      'roundNumber': _currentRound,
      'promptId': _currentPrompt.id,
      'promptText': _currentPrompt.text,
      'promptMood': _currentPrompt.mood.name,
      'tallies': tallies,
      'winnerIds': winnerIds,
      'isTie': isTie,
      'isUnanimous': isUnanimous,
      'reactionCounts': <String, int>{},
    };
    _latestResult = result;
    _completedRounds.add(result);
    _phase = 'roundReveal';
  }

  void _syncLatestReactionCounts() {
    final counts = <String, int>{};
    for (final name in _roundReactionsByPlayer.values) {
      counts[name] = (counts[name] ?? 0) + 1;
    }
    if (_latestResult != null) {
      _latestResult!['reactionCounts'] = counts;
    }
  }

  List<Map<String, dynamic>> _buildAwards() {
    if (_completedRounds.isEmpty) return const [];
    final winCounts = <String, int>{for (final p in players) p.id: 0};
    final totalVotes = <String, int>{for (final p in players) p.id: 0};
    for (final r in _completedRounds) {
      for (final id in (r['winnerIds'] as List<dynamic>).cast<String>()) {
        winCounts[id] = (winCounts[id] ?? 0) + 1;
      }
      for (final t
          in (r['tallies'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        final id = t['playerId'] as String;
        totalVotes[id] = (totalVotes[id] ?? 0) + (t['votes'] as int);
      }
    }

    final awards = <Map<String, dynamic>>[];
    final maxWins = winCounts.values.fold<int>(0, (a, b) => a > b ? a : b);
    if (maxWins > 0) {
      final recipients = [
        for (final p in players)
          if (winCounts[p.id] == maxWins) p.id,
      ];
      awards.add({
        'title': 'Main Character',
        'subtitle':
            'Picked by the room in $maxWins ${maxWins == 1 ? 'round' : 'rounds'}.',
        'recipientIds': recipients,
      });
    }

    final minVotes = totalVotes.values.reduce((a, b) => a < b ? a : b);
    final maxVotes = totalVotes.values.reduce((a, b) => a > b ? a : b);
    if (minVotes < maxVotes) {
      final innocents = [
        for (final p in players)
          if (totalVotes[p.id] == minVotes) p.id,
      ];
      awards.add({
        'title': 'Certified Innocent',
        'subtitle': minVotes == 0
            ? 'Zero votes all game — spotless reputation.'
            : 'Fewest votes received ($minVotes).',
        'recipientIds': innocents,
      });
    }
    return awards;
  }

  @override
  Map<String, dynamic> projectForPlayer(String viewerPlayerId) {
    final map = <String, dynamic>{
      'kind': 'whosThat',
      'phase': _phase,
      'currentRound': _currentRound,
      'totalRounds': totalRounds,
      'prompt': {
        'id': _currentPrompt.id,
        'text': _currentPrompt.text,
        'mood': _currentPrompt.mood.name,
      },
      'lockedVoteCount': _votedPlayerIds.length,
      'totalVoters': players.length,
      'hasViewerVoted': _votedPlayerIds.contains(viewerPlayerId),
    };

    if (_phase == 'roundReveal' || _phase == 'defense') {
      map['latestResult'] = Map<String, dynamic>.from(_latestResult!);
      map['viewerReaction'] = _roundReactionsByPlayer[viewerPlayerId];
    }
    if (_phase == 'gameOver') {
      map['completedRounds'] = [
        for (final r in _completedRounds) Map<String, dynamic>.from(r),
      ];
      map['awards'] = _buildAwards();
    }
    return map;
  }

  void _requireHost(bool isHost) {
    if (!isHost) {
      throw const CompanionActionError(
        'host_only',
        'Only the room host can do that.',
      );
    }
  }

  void _requirePhase(String expected) {
    if (_phase != expected) {
      throw CompanionActionError(
        'invalid_phase',
        'Action not allowed during $_phase.',
      );
    }
  }
}

// =============================================================================
// 2. DARE ROULETTE (Synchronized Spin-the-Bottle + Chosen-Player Mystery Cards)
// =============================================================================

class CompanionDareRouletteSession implements CompanionGameSession {
  CompanionDareRouletteSession({
    required List<Player> players,
    required List<DarePrompt> dares,
    required DareCategory initialCategory,
    Random? random,
  }) : players = List.unmodifiable(players),
       _allDares = List.unmodifiable(dares),
       _category = initialCategory,
       _random = random ?? Random();

  @override
  GameId get gameId => GameId.dareRoulette;

  final List<Player> players;
  final List<DarePrompt> _allDares;
  final Random _random;

  DareCategory _category;
  String _phase = 'readyToSpin';
  int _roundNumber = 1;
  int _spinId = 0;
  double _bottleAngle = 0;
  Map<String, dynamic>? _activeSpinPlan;
  Player? _selectedPlayer;

  List<DarePrompt> _mysteryOptions = const [];
  int? _pickedCardIndex;
  DarePrompt? _activeDare;
  bool _rerolledThisTurn = false;

  final Set<String> _usedDareIds = {};
  final Map<String, String> _roundReactionsByPlayer = {};
  final List<Map<String, dynamic>> _history = [];
  int _acceptedCount = 0;
  int _skippedCount = 0;
  int _rerollCount = 0;

  List<DarePrompt> _poolForCategory(DareCategory cat) {
    final matching = _allDares.where((d) => d.category == cat).toList();
    return matching.isNotEmpty ? matching : _allDares.toList();
  }

  List<DarePrompt> _drawThreeMysteryDares() {
    final pool = _poolForCategory(_category);
    final unused = pool.where((d) => !_usedDareIds.contains(d.id)).toList()
      ..shuffle(_random);
    final picked = <DarePrompt>[];
    for (final d in unused) {
      if (picked.length == 3) break;
      picked.add(d);
    }
    if (picked.length < 3) {
      final remaining =
          pool.where((d) => !picked.any((p) => p.id == d.id)).toList()
            ..shuffle(_random);
      for (final d in remaining) {
        if (picked.length == 3) break;
        picked.add(d);
      }
    }
    return List.unmodifiable(picked);
  }

  @override
  void handleAction({
    required String actorPlayerId,
    required bool actorIsHost,
    required String action,
    required Map<String, dynamic> payload,
  }) {
    switch (action) {
      case 'setCategory':
        _requireHost(actorIsHost);
        _requirePhase('readyToSpin');
        final catName = payload['category'];
        if (catName is! String ||
            !DareCategory.values.any((c) => c.name == catName)) {
          throw const CompanionActionError(
            'invalid_category',
            'Unsupported dare category.',
          );
        }
        _category = DareCategory.values.byName(catName);
      case 'spinBottle':
        _requirePhase('readyToSpin');
        final targetIndex = _random.nextInt(players.length);
        final startAngle = _bottleAngle;
        final targetAngle = BottleSpinMath.computeTargetAngle(
          currentAngle: startAngle,
          targetPlayerIndex: targetIndex,
          playerCount: players.length,
          fullRotations: 5 + _random.nextInt(3),
        );
        _spinId++;
        _activeSpinPlan = {
          'startAngle': startAngle,
          'targetAngle': targetAngle,
          'targetPlayerIndex': targetIndex,
          'targetPlayerId': players[targetIndex].id,
        };
        _bottleAngle = targetAngle;
        _selectedPlayer = players[targetIndex];
        _mysteryOptions = const [];
        _pickedCardIndex = null;
        _activeDare = null;
        _rerolledThisTurn = false;
        _roundReactionsByPlayer.clear();
        _phase = 'playerRevealed';
      case 'beginMysterySelection':
        _requirePhase('playerRevealed');
        _requireChosenOrHost(actorPlayerId, actorIsHost);
        _mysteryOptions = _drawThreeMysteryDares();
        _phase = 'choosingMysteryCard';
      case 'selectMysteryCard':
        _requirePhase('choosingMysteryCard');
        _requireChosenOrHost(actorPlayerId, actorIsHost);
        final index = payload['cardIndex'];
        if (index is! num ||
            index.toInt() < 0 ||
            index.toInt() >= _mysteryOptions.length) {
          throw const CompanionActionError(
            'invalid_card',
            'Pick one of the available mystery cards.',
          );
        }
        _pickedCardIndex = index.toInt();
        _activeDare = _mysteryOptions[_pickedCardIndex!];
        _usedDareIds.add(_activeDare!.id);
        _phase = 'dareRevealed';
      case 'rerollDare':
        _requirePhase('dareRevealed');
        _requireChosenOrHost(actorPlayerId, actorIsHost);
        if (_rerolledThisTurn) {
          throw const CompanionActionError(
            'reroll_used',
            'You already used your one reroll this turn.',
          );
        }
        final pool = _poolForCategory(_category);
        final candidates =
            pool
                .where(
                  (d) =>
                      d.id != _activeDare?.id && !_usedDareIds.contains(d.id),
                )
                .toList()
              ..shuffle(_random);
        final fallback = pool.where((d) => d.id != _activeDare?.id).toList()
          ..shuffle(_random);
        final replacement = candidates.isNotEmpty
            ? candidates.first
            : (fallback.isNotEmpty ? fallback.first : _activeDare!);
        _activeDare = replacement;
        _usedDareIds.add(replacement.id);
        _rerolledThisTurn = true;
        _rerollCount++;
      case 'acceptDare':
        _requirePhase('dareRevealed');
        _requireChosenOrHost(actorPlayerId, actorIsHost);
        _phase = 'challengeInProgress';
      case 'completeChallenge':
        _requirePhase('challengeInProgress');
        _requireChosenOrHost(actorPlayerId, actorIsHost);
        _acceptedCount++;
        _roundReactionsByPlayer.clear();
        _phase = 'groupReaction';
      case 'skipDare':
        if (_phase != 'dareRevealed' && _phase != 'challengeInProgress') {
          throw const CompanionActionError(
            'invalid_phase',
            'Cannot skip right now.',
          );
        }
        _requireChosenOrHost(actorPlayerId, actorIsHost);
        _skippedCount++;
        _history.add({
          'roundNumber': _roundNumber,
          'playerId': _selectedPlayer!.id,
          'dareText': _activeDare!.text,
          'category': _activeDare!.category.name,
          'skipped': true,
          'reactionCounts': <String, int>{},
        });
        _phase = 'roundComplete';
      case 'submitReaction':
        _requirePhase('groupReaction');
        final reactionName = payload['reaction'];
        if (reactionName is! String ||
            !GroupReaction.values.any((r) => r.name == reactionName)) {
          throw const CompanionActionError(
            'invalid_reaction',
            'Unsupported reaction.',
          );
        }
        if (_roundReactionsByPlayer.containsKey(actorPlayerId)) {
          throw const CompanionActionError(
            'duplicate_reaction',
            'You already rated this dare.',
          );
        }
        _roundReactionsByPlayer[actorPlayerId] = reactionName;
        if (_roundReactionsByPlayer.length >= players.length) {
          _commitCompletedDare();
        }
      case 'finishReactions':
        _requireHost(actorIsHost);
        _requirePhase('groupReaction');
        _commitCompletedDare();
      case 'nextRound':
        _requireHost(actorIsHost);
        _requirePhase('roundComplete');
        _roundNumber++;
        _selectedPlayer = null;
        _activeSpinPlan = null;
        _mysteryOptions = const [];
        _pickedCardIndex = null;
        _activeDare = null;
        _rerolledThisTurn = false;
        _roundReactionsByPlayer.clear();
        _phase = 'readyToSpin';
      case 'finishGame':
        _requireHost(actorIsHost);
        if (_history.isEmpty) {
          throw const CompanionActionError(
            'no_rounds',
            'Finish at least one round before opening recap.',
          );
        }
        _phase = 'gameOver';
      case 'playAgain':
        _requireHost(actorIsHost);
        _requirePhase('gameOver');
        _roundNumber = 1;
        _acceptedCount = 0;
        _skippedCount = 0;
        _rerollCount = 0;
        _history.clear();
        _selectedPlayer = null;
        _activeSpinPlan = null;
        _mysteryOptions = const [];
        _pickedCardIndex = null;
        _activeDare = null;
        _rerolledThisTurn = false;
        _roundReactionsByPlayer.clear();
        _phase = 'readyToSpin';
      default:
        throw CompanionActionError('unknown_action', 'Unknown action: $action');
    }
  }

  void _commitCompletedDare() {
    final counts = <String, int>{};
    for (final name in _roundReactionsByPlayer.values) {
      counts[name] = (counts[name] ?? 0) + 1;
    }
    _history.add({
      'roundNumber': _roundNumber,
      'playerId': _selectedPlayer!.id,
      'dareText': _activeDare!.text,
      'category': _activeDare!.category.name,
      'skipped': false,
      'reactionCounts': counts,
    });
    _phase = 'roundComplete';
  }

  @override
  Map<String, dynamic> projectForPlayer(String viewerPlayerId) {
    final reactionCounts = <String, int>{};
    for (final name in _roundReactionsByPlayer.values) {
      reactionCounts[name] = (reactionCounts[name] ?? 0) + 1;
    }

    return {
      'kind': 'dareRoulette',
      'phase': _phase,
      'roundNumber': _roundNumber,
      'category': _category.name,
      'bottleAngle': _bottleAngle,
      'spinId': _spinId,
      if (_activeSpinPlan != null)
        'spinPlan': Map<String, dynamic>.from(_activeSpinPlan!),
      if (_selectedPlayer != null) 'selectedPlayerId': _selectedPlayer!.id,
      // Never leak unpicked mystery dare texts over the wire.
      'mysteryCardCount': _mysteryOptions.length,
      if (_pickedCardIndex != null) 'pickedCardIndex': _pickedCardIndex,
      if (_activeDare != null &&
          (_phase == 'dareRevealed' ||
              _phase == 'challengeInProgress' ||
              _phase == 'groupReaction' ||
              _phase == 'roundComplete'))
        'activeDare': {
          'id': _activeDare!.id,
          'text': _activeDare!.text,
          'category': _activeDare!.category.name,
          if (_activeDare!.durationSeconds != null)
            'durationSeconds': _activeDare!.durationSeconds,
        },
      'canReroll': !_rerolledThisTurn,
      'acceptedCount': _acceptedCount,
      'skippedCount': _skippedCount,
      'rerollCount': _rerollCount,
      'completedRounds': _history.length,
      'reactionCounts': reactionCounts,
      'viewerReaction': _roundReactionsByPlayer[viewerPlayerId],
      if (_phase == 'roundComplete' && _history.isNotEmpty)
        'latestRecord': Map<String, dynamic>.from(_history.last),
      if (_phase == 'gameOver')
        'history': [for (final h in _history) Map<String, dynamic>.from(h)],
    };
  }

  void _requireHost(bool isHost) {
    if (!isHost) {
      throw const CompanionActionError(
        'host_only',
        'Only the room host can do that.',
      );
    }
  }

  void _requireChosenOrHost(String actorId, bool isHost) {
    if (!isHost && actorId != _selectedPlayer?.id) {
      throw const CompanionActionError(
        'not_your_turn',
        'Only the chosen player (or host) can act right now.',
      );
    }
  }

  void _requirePhase(String expected) {
    if (_phase != expected) {
      throw CompanionActionError(
        'invalid_phase',
        'Action not allowed during $_phase.',
      );
    }
  }
}

// =============================================================================
// 3. THE IMPOSTOR (Private Per-Device Secret Role Delivery + Simultaneous Vote)
// =============================================================================

class CompanionImpostorSession implements CompanionGameSession {
  CompanionImpostorSession({
    required List<Player> players,
    required List<ImpostorPack> packs,
    required this.mood,
    Random? random,
  }) : players = List.unmodifiable(players),
       _random = random ?? Random(),
       _deck = DeckQueue(items: packs, preferredMood: mood, random: random) {
    _dealRound(incrementRound: false);
  }

  @override
  GameId get gameId => GameId.impostor;

  final List<Player> players;
  final PartyMood mood;
  final Random _random;
  final DeckQueue<ImpostorPack> _deck;

  late ImpostorPack _currentPack;
  String _phase = 'roleReveal';
  int _roundNumber = 1;
  int _impostorIndex = 0;
  int _startingSpeakerIndex = 0;

  final Set<String> _roleReadyIds = {};
  final List<Map<String, dynamic>> _clueTurns = [];
  final Set<String> _votedPlayerIds = {};
  final Map<String, int> _voteCounts = {};

  List<Map<String, dynamic>> _tallies = const [];
  List<String> _accusedPlayerIds = const [];
  bool _wasTieVote = false;
  bool _wasCaughtByVote = false;
  List<String> _wordChoices = const [];
  String? _outcome;
  String? _guessedWord;
  List<Map<String, dynamic>> _awards = const [];

  int get recommendedClueLaps => players.length <= 4 ? 2 : 1;
  int get totalClueTurns => players.length * recommendedClueLaps;
  int get recommendedDiscussionSeconds => players.length <= 4 ? 45 : 60;

  List<Player> get _speakerOrder => [
    for (var i = 0; i < players.length; i++)
      players[(_startingSpeakerIndex + i) % players.length],
  ];

  Player? get _currentSpeaker {
    if (_clueTurns.length >= totalClueTurns) return null;
    return _speakerOrder[_clueTurns.length % players.length];
  }

  int get _currentClueLap {
    if (_clueTurns.length >= totalClueTurns) return recommendedClueLaps;
    return (_clueTurns.length ~/ players.length) + 1;
  }

  void _dealRound({required bool incrementRound}) {
    if (incrementRound) _roundNumber++;
    _currentPack = _deck.next();
    _impostorIndex = _random.nextInt(players.length);
    _startingSpeakerIndex = _random.nextInt(players.length);
    _roleReadyIds.clear();
    _clueTurns.clear();
    _votedPlayerIds.clear();
    _voteCounts.clear();
    _tallies = const [];
    _accusedPlayerIds = const [];
    _wasTieVote = false;
    _wasCaughtByVote = false;
    _wordChoices = const [];
    _outcome = null;
    _guessedWord = null;
    _awards = const [];
    _phase = 'roleReveal';
  }

  @override
  void handleAction({
    required String actorPlayerId,
    required bool actorIsHost,
    required String action,
    required Map<String, dynamic> payload,
  }) {
    switch (action) {
      case 'confirmRoleReady':
        _requirePhase('roleReveal');
        _roleReadyIds.add(actorPlayerId);
        if (_roleReadyIds.length >= players.length) {
          _phase = 'clueRound';
        }
      case 'startClues':
        _requireHost(actorIsHost);
        _requirePhase('roleReveal');
        _phase = 'clueRound';
      case 'skipWordAndRedeal':
        _requireHost(actorIsHost);
        if (_phase != 'roleReveal' &&
            _phase != 'clueRound' &&
            _phase != 'discussion') {
          throw const CompanionActionError(
            'invalid_phase',
            'Cannot redeal once voting has started.',
          );
        }
        _dealRound(incrementRound: false);
      case 'recordClueTurn':
        _requirePhase('clueRound');
        final speaker = _currentSpeaker;
        if (speaker == null) {
          throw const CompanionActionError(
            'clues_done',
            'All clue turns are already complete.',
          );
        }
        if (!actorIsHost && actorPlayerId != speaker.id) {
          throw const CompanionActionError(
            'not_your_turn',
            'Wait for the active speaker to finish their clue.',
          );
        }
        final rawNote = payload['note'];
        final cleaned = rawNote is String ? rawNote.trim() : null;
        final bounded = (cleaned == null || cleaned.isEmpty)
            ? null
            : (cleaned.length > 60 ? cleaned.substring(0, 60) : cleaned);
        _clueTurns.add({
          'playerId': speaker.id,
          'lapNumber': _currentClueLap,
          'turnNumber': _clueTurns.length + 1,
          'note': ?bounded,
        });
        if (_clueTurns.length >= totalClueTurns) {
          _phase = 'discussion';
        }
      case 'startDiscussion':
        _requireHost(actorIsHost);
        _requirePhase('clueRound');
        _phase = 'discussion';
      case 'beginVoting':
        _requireHost(actorIsHost);
        if (_phase != 'clueRound' && _phase != 'discussion') {
          throw const CompanionActionError(
            'invalid_phase',
            'Cannot open voting right now.',
          );
        }
        _votedPlayerIds.clear();
        _voteCounts.clear();
        _phase = 'voting';
      case 'submitVote':
        _requirePhase('voting');
        final suspectId = payload['suspectId'];
        if (suspectId is! String || !players.any((p) => p.id == suspectId)) {
          throw const CompanionActionError(
            'invalid_suspect',
            'Pick a valid suspect from the room.',
          );
        }
        if (suspectId == actorPlayerId) {
          throw const CompanionActionError(
            'no_self_vote',
            'You cannot vote for yourself.',
          );
        }
        if (_votedPlayerIds.contains(actorPlayerId)) {
          throw const CompanionActionError(
            'duplicate_vote',
            'Your suspect vote is already locked in.',
          );
        }
        _votedPlayerIds.add(actorPlayerId);
        _voteCounts[suspectId] = (_voteCounts[suspectId] ?? 0) + 1;
        if (_votedPlayerIds.length >= players.length) {
          _revealAccusation();
        }
      case 'revealAccusation':
        _requireHost(actorIsHost);
        _requirePhase('voting');
        if (_votedPlayerIds.isEmpty) {
          throw const CompanionActionError(
            'no_votes',
            'Wait for at least one vote before revealing.',
          );
        }
        _revealAccusation();
      case 'proceedFromAccusation':
        _requireHost(actorIsHost);
        _requirePhase('accusationReveal');
        if (_wasCaughtByVote) {
          final options = <String>[
            _currentPack.secretWord,
            ..._currentPack.decoys.take(5),
          ]..shuffle(_random);
          _wordChoices = List.unmodifiable(options);
          _phase = 'impostorGuess';
        } else {
          _outcome = 'impostorEscaped';
          _awards = _buildAwards();
          _phase = 'roundResult';
        }
      case 'submitImpostorGuess':
        _requirePhase('impostorGuess');
        final impostorId = players[_impostorIndex].id;
        if (!actorIsHost && actorPlayerId != impostorId) {
          throw const CompanionActionError(
            'not_impostor',
            'Only The Impostor can make the final word guess.',
          );
        }
        final word = payload['word'];
        if (word is! String || !_wordChoices.contains(word)) {
          throw const CompanionActionError(
            'invalid_word',
            'Pick one of the 6 word options.',
          );
        }
        _guessedWord = word;
        _outcome = word == _currentPack.secretWord
            ? 'impostorGuessedWord'
            : 'crewCaughtImpostor';
        _awards = _buildAwards();
        _phase = 'roundResult';
      case 'skipImpostorGuess':
        _requirePhase('impostorGuess');
        final impostorId = players[_impostorIndex].id;
        if (!actorIsHost && actorPlayerId != impostorId) {
          throw const CompanionActionError(
            'not_impostor',
            'Only The Impostor (or host) can skip the final guess.',
          );
        }
        _guessedWord = null;
        _outcome = 'crewCaughtImpostor';
        _awards = _buildAwards();
        _phase = 'roundResult';
      case 'startNextRound':
        _requireHost(actorIsHost);
        _requirePhase('roundResult');
        _dealRound(incrementRound: true);
      default:
        throw CompanionActionError('unknown_action', 'Unknown action: $action');
    }
  }

  void _revealAccusation() {
    final sorted = [
      for (final p in players)
        {'playerId': p.id, 'votes': _voteCounts[p.id] ?? 0},
    ]..sort((a, b) => (b['votes'] as int).compareTo(a['votes'] as int));
    _tallies = List.unmodifiable(sorted);

    final topVotes = _tallies.first['votes'] as int;
    final topIds = [
      for (final t in _tallies)
        if (t['votes'] == topVotes) t['playerId'] as String,
    ];
    _accusedPlayerIds = List.unmodifiable(topIds);
    _wasTieVote = topIds.length > 1;
    final impostorId = players[_impostorIndex].id;
    _wasCaughtByVote = !_wasTieVote && topIds.first == impostorId;
    _phase = 'accusationReveal';
  }

  List<Map<String, dynamic>> _buildAwards() {
    final impostor = players[_impostorIndex];
    final impostorVotes = _voteCounts[impostor.id] ?? 0;
    final nonImpostorIds = [
      for (final p in players)
        if (p.id != impostor.id) p.id,
    ];
    final awards = <Map<String, dynamic>>[];

    if (_outcome == 'impostorEscaped' && impostorVotes == 0) {
      awards.add({
        'title': 'Master Manipulator',
        'subtitle': 'Escaped without catching a single suspicion vote.',
        'recipientIds': [impostor.id],
      });
    } else if (_outcome == 'impostorGuessedWord') {
      awards.add({
        'title': 'Smoothest Bluff',
        'subtitle': 'Caught in the vote and still nailed the secret word.',
        'recipientIds': [impostor.id],
      });
    } else if (_outcome == 'impostorEscaped') {
      awards.add({
        'title': 'Best Poker Face',
        'subtitle': _wasTieVote
            ? 'Split the room and slipped away on a tie.'
            : 'Survived the vote and walked away undetected.',
        'recipientIds': [impostor.id],
      });
    } else if (_outcome == 'crewCaughtImpostor' &&
        impostorVotes == nonImpostorIds.length) {
      awards.add({
        'title': 'Eagle-Eyed Crew',
        'subtitle': 'Every crewmate locked onto The Impostor.',
        'recipientIds': nonImpostorIds,
      });
    }

    return List.unmodifiable(awards);
  }

  @override
  Map<String, dynamic> projectForPlayer(String viewerPlayerId) {
    final impostorId = players[_impostorIndex].id;
    final viewerIsImpostor = viewerPlayerId == impostorId;

    // STRICT WIRE-LEVEL PRIVACY:
    // - Impostor NEVER receives secretWord before roundResult.
    // - Regular player NEVER receives impostorId or impostorHint before
    //   their permitted reveal phases.
    final privateRole = viewerIsImpostor
        ? <String, dynamic>{'isImpostor': true, 'hint': _currentPack.hint}
        : <String, dynamic>{
            'isImpostor': false,
            'secretWord': _currentPack.secretWord,
          };

    final map = <String, dynamic>{
      'kind': 'impostor',
      'phase': _phase,
      'roundNumber': _roundNumber,
      'category': _currentPack.category,
      'privateRole': privateRole,
      'readyPlayerIds': _roleReadyIds.toList(growable: false),
      'hasViewerConfirmedRole': _roleReadyIds.contains(viewerPlayerId),
      'startingSpeakerId': players[_startingSpeakerIndex].id,
      'speakerOrderIds': [for (final p in _speakerOrder) p.id],
      'recommendedLaps': recommendedClueLaps,
      'currentLap': _currentClueLap,
      'totalClueTurns': totalClueTurns,
      if (_currentSpeaker != null) 'currentSpeakerId': _currentSpeaker!.id,
      'clueTurns': [for (final t in _clueTurns) Map<String, dynamic>.from(t)],
      'discussionSeconds': recommendedDiscussionSeconds,
      'lockedVoteCount': _votedPlayerIds.length,
      'totalVoters': players.length,
      'hasViewerVoted': _votedPlayerIds.contains(viewerPlayerId),
    };

    if (_phase == 'accusationReveal' ||
        _phase == 'impostorGuess' ||
        _phase == 'roundResult') {
      map['tallies'] = _tallies;
      map['accusedPlayerIds'] = _accusedPlayerIds;
      map['wasTieVote'] = _wasTieVote;
    }

    if (_phase == 'impostorGuess' || _phase == 'roundResult') {
      map['revealedImpostorId'] = impostorId;
    }

    if (_phase == 'impostorGuess') {
      map['wordChoices'] = _wordChoices;
    }

    if (_phase == 'roundResult') {
      map['outcome'] = _outcome;
      map['secretWord'] = _currentPack.secretWord;
      map['impostorHint'] = _currentPack.hint;
      if (_guessedWord != null) map['guessedWord'] = _guessedWord;
      map['awards'] = _awards;
    }

    return map;
  }

  void _requireHost(bool isHost) {
    if (!isHost) {
      throw const CompanionActionError(
        'host_only',
        'Only the room host can do that.',
      );
    }
  }

  void _requirePhase(String expected) {
    if (_phase != expected) {
      throw CompanionActionError(
        'invalid_phase',
        'Action not allowed during $_phase.',
      );
    }
  }
}
