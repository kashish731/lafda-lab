import 'dart:math';

import '../models/dare_category.dart';
import '../models/group_reaction.dart';
import '../models/party_rules.dart';
import '../models/player.dart';
import '../models/prompts.dart';
import 'bottle_spin_math.dart';

/// Complete round lifecycle for Spin-the-Bottle *Dare Roulette*.
enum DareRoulettePhase {
  readyToSpin,
  spinning,
  playerRevealed,
  choosingMysteryCard,
  dareRevealed,
  challengeInProgress,
  groupReaction,
  roundComplete,
  gameOver,
}

/// Immutable spin trajectory computed BEFORE animation starts so the bottle
/// animation and underlying random selection always agree.
class BottleSpinPlan {
  const BottleSpinPlan({
    required this.targetPlayerIndex,
    required this.targetPlayer,
    required this.startAngle,
    required this.targetAngle,
    required this.fullRotations,
  });

  final int targetPlayerIndex;
  final Player targetPlayer;
  final double startAngle;
  final double targetAngle;
  final int fullRotations;
}

/// Outcome record for a single completed or skipped Dare Roulette turn.
class DareTurnRecord {
  const DareTurnRecord({
    required this.roundNumber,
    required this.player,
    required this.prompt,
    required this.accepted,
    this.reaction,
  });

  final int roundNumber;
  final Player player;
  final DarePrompt prompt;
  final bool accepted;
  final GroupReaction? reaction;
}

/// Pure-Dart state machine for Spin-the-Bottle *Dare Roulette*.
///
/// Key invariants:
/// - Target player is chosen fairly via Dart's [Random] BEFORE spin animation.
/// - Final bottle angle is deterministically derived from that player's seat.
/// - Concurrent spins are rejected while [phase] is [DareRoulettePhase.spinning].
/// - Three unique mystery dare options are pre-selected by the engine before
///   the mystery cards are displayed; animation never decides the dare.
/// - Rerolling swaps the dare once per turn for the SAME selected player.
/// - Skipping is always allowed during reveal or active challenge and never
///   silently ends the game.
class DareRouletteEngine {
  DareRouletteEngine({
    required List<Player> players,
    required List<DarePrompt> dares,
    required DareCategory initialCategory,
    Random? random,
  }) : assert(
         players.length >= PartyRules.minPlayers &&
             players.length <= PartyRules.maxPlayers,
       ),
       assert(dares.isNotEmpty),
       players = List.unmodifiable(players),
       _allDares = List.unmodifiable(dares),
       _category = initialCategory,
       _random = random ?? Random();

  static const int mysteryCardCount = 3;

  final List<Player> players;
  final List<DarePrompt> _allDares;
  final Random _random;
  final Set<String> _usedDareIds = {};
  final List<DareTurnRecord> _history = [];

  DareCategory _category;
  DareRoulettePhase _phase = DareRoulettePhase.readyToSpin;
  int _roundNumber = 1;
  double _bottleAngle = 0;
  BottleSpinPlan? _activeSpin;
  Player? _selectedPlayer;
  int? _selectedPlayerIndex;
  List<DarePrompt> _mysteryOptions = const [];
  int? _selectedMysteryIndex;
  DarePrompt? _currentDare;
  bool _rerollUsed = false;

  DareCategory get category => _category;
  DareRoulettePhase get phase => _phase;
  int get roundNumber => _roundNumber;
  double get bottleAngle => _bottleAngle;
  BottleSpinPlan? get activeSpin => _activeSpin;
  Player? get selectedPlayer => _selectedPlayer;
  int? get selectedPlayerIndex => _selectedPlayerIndex;

  /// Immutable mystery card options for the current turn (up to 3 unique dares).
  List<DarePrompt> get mysteryOptions => _mysteryOptions;
  int? get selectedMysteryIndex => _selectedMysteryIndex;
  DarePrompt? get currentDare => _currentDare;
  bool get isSpinning => _phase == DareRoulettePhase.spinning;
  bool get rerollUsedThisTurn => _rerollUsed;

  /// Reroll is available once per turn on the revealed dare screen.
  bool get canReroll =>
      _phase == DareRoulettePhase.dareRevealed && !_rerollUsed;

  Set<String> get usedDareIds => Set.unmodifiable(_usedDareIds);
  List<DareTurnRecord> get history => List.unmodifiable(_history);
  DareTurnRecord? get latestRecord => _history.isEmpty ? null : _history.last;
  int get completedRounds => _history.length;
  int get acceptedCount => _history.where((r) => r.accepted).length;
  int get skippedCount => _history.where((r) => !r.accepted).length;

  int acceptedByPlayer(String playerId) =>
      _history.where((r) => r.accepted && r.player.id == playerId).length;

  int reactionCount(GroupReaction reaction) =>
      _history.where((r) => r.reaction == reaction).length;

  /// Updates the active [DareCategory] between spins.
  void setCategory(DareCategory nextCategory) {
    if (_phase != DareRoulettePhase.readyToSpin) {
      throw StateError('Category can only be changed between spins.');
    }
    _category = nextCategory;
  }

  /// Fairly selects a random active player BEFORE starting the bottle
  /// animation and computes the exact target rotation angle.
  BottleSpinPlan startSpin() {
    if (_phase != DareRoulettePhase.readyToSpin) {
      throw StateError('Cannot start spin from $_phase.');
    }

    final targetIndex = _random.nextInt(players.length);
    final rotations = 5 + _random.nextInt(3); // 5..7 full clockwise rotations.
    final targetAngle = BottleSpinMath.computeTargetAngle(
      currentAngle: _bottleAngle,
      targetPlayerIndex: targetIndex,
      playerCount: players.length,
      fullRotations: rotations,
    );

    final plan = BottleSpinPlan(
      targetPlayerIndex: targetIndex,
      targetPlayer: players[targetIndex],
      startAngle: _bottleAngle,
      targetAngle: targetAngle,
      fullRotations: rotations,
    );

    _activeSpin = plan;
    _selectedPlayerIndex = targetIndex;
    _selectedPlayer = plan.targetPlayer;
    _mysteryOptions = const [];
    _selectedMysteryIndex = null;
    _currentDare = null;
    _rerollUsed = false;
    _phase = DareRoulettePhase.spinning;
    return plan;
  }

  /// Finalises the active spin once the visual bottle reaches its target angle.
  void completeSpin() {
    if (_phase != DareRoulettePhase.spinning || _activeSpin == null) {
      throw StateError('No active spin to complete.');
    }
    _bottleAngle = _activeSpin!.targetAngle;
    _phase = DareRoulettePhase.playerRevealed;
  }

  /// Prepares up to [mysteryCardCount] unique mystery dare cards and advances
  /// from [DareRoulettePhase.playerRevealed] to [DareRoulettePhase.choosingMysteryCard].
  List<DarePrompt> beginMysterySelection() {
    if (_phase != DareRoulettePhase.playerRevealed || _selectedPlayer == null) {
      throw StateError('Cannot start mystery selection from $_phase.');
    }
    _mysteryOptions = List.unmodifiable(_drawUniqueOptions(mysteryCardCount));
    _selectedMysteryIndex = null;
    _currentDare = null;
    _rerollUsed = false;
    _phase = DareRoulettePhase.choosingMysteryCard;
    return _mysteryOptions;
  }

  /// Locks in the mystery card at [cardIndex] and reveals its dare.
  ///
  /// Rejects duplicate selections or out-of-range indices.
  DarePrompt selectMysteryCard(int cardIndex) {
    if (_phase != DareRoulettePhase.choosingMysteryCard) {
      throw StateError('Cannot select mystery card from $_phase.');
    }
    if (_selectedMysteryIndex != null) {
      throw StateError('A mystery card has already been selected this turn.');
    }
    if (cardIndex < 0 || cardIndex >= _mysteryOptions.length) {
      throw RangeError.index(cardIndex, _mysteryOptions, 'cardIndex');
    }

    final chosen = _mysteryOptions[cardIndex];
    _selectedMysteryIndex = cardIndex;
    _currentDare = chosen;
    _usedDareIds.add(chosen.id);
    _phase = DareRoulettePhase.dareRevealed;
    return chosen;
  }

  /// Swaps the revealed dare once per turn WITHOUT changing the selected player.
  DarePrompt rerollDare() {
    if (!canReroll || _currentDare == null) {
      throw StateError('Reroll is not available right now.');
    }
    final previousId = _currentDare!.id;
    final replacement = _drawSingleReplacement(excludingId: previousId);
    _currentDare = replacement;
    _usedDareIds.add(replacement.id);
    _rerollUsed = true;
    return replacement;
  }

  /// Moves from [DareRoulettePhase.dareRevealed] into active performance.
  void acceptDare() {
    if (_phase != DareRoulettePhase.dareRevealed || _currentDare == null) {
      throw StateError('Cannot accept dare from $_phase.');
    }
    _phase = DareRoulettePhase.challengeInProgress;
  }

  /// Marks the active challenge performed and opens lightweight group reactions.
  void completeChallenge() {
    if (_phase != DareRoulettePhase.challengeInProgress ||
        _selectedPlayer == null ||
        _currentDare == null) {
      throw StateError('Cannot complete challenge from $_phase.');
    }
    _phase = DareRoulettePhase.groupReaction;
  }

  /// Records the group's reaction for a completed dare and finishes the turn.
  void submitReaction(GroupReaction reaction) {
    if (_phase != DareRoulettePhase.groupReaction) {
      throw StateError('Cannot submit reaction from $_phase.');
    }
    _recordTurn(accepted: true, reaction: reaction);
  }

  /// Finishes a completed dare without selecting a reaction.
  void skipReaction() {
    if (_phase != DareRoulettePhase.groupReaction) {
      throw StateError('Cannot skip reaction from $_phase.');
    }
    _recordTurn(accepted: true);
  }

  /// Always permitted during reveal or active performance; never ends the game.
  void skipDare() {
    final canSkip =
        _phase == DareRoulettePhase.dareRevealed ||
        _phase == DareRoulettePhase.challengeInProgress;
    if (!canSkip || _selectedPlayer == null || _currentDare == null) {
      throw StateError('Cannot skip dare from $_phase.');
    }
    _recordTurn(accepted: false);
  }

  /// Returns to the circular spinner for the next round while keeping the
  /// player list, bottle angle, used-dare history, and round records intact.
  void nextRound() {
    if (_phase != DareRoulettePhase.roundComplete) {
      throw StateError('Cannot start next round from $_phase.');
    }
    _roundNumber++;
    _activeSpin = null;
    _selectedPlayer = null;
    _selectedPlayerIndex = null;
    _mysteryOptions = const [];
    _selectedMysteryIndex = null;
    _currentDare = null;
    _rerollUsed = false;
    _phase = DareRoulettePhase.readyToSpin;
  }

  /// Moves to the end-of-game recap screen.
  void finishGame() {
    if (_phase == DareRoulettePhase.spinning) {
      throw StateError('Cannot finish while bottle is spinning.');
    }
    _phase = DareRoulettePhase.gameOver;
  }

  /// Resets round history and returns to Round 1 with the same players.
  void playAgain() {
    _roundNumber = 1;
    _bottleAngle = 0;
    _activeSpin = null;
    _selectedPlayer = null;
    _selectedPlayerIndex = null;
    _mysteryOptions = const [];
    _selectedMysteryIndex = null;
    _currentDare = null;
    _rerollUsed = false;
    _usedDareIds.clear();
    _history.clear();
    _phase = DareRoulettePhase.readyToSpin;
  }

  void _recordTurn({required bool accepted, GroupReaction? reaction}) {
    _history.add(
      DareTurnRecord(
        roundNumber: _roundNumber,
        player: _selectedPlayer!,
        prompt: _currentDare!,
        accepted: accepted,
        reaction: reaction,
      ),
    );
    _phase = DareRoulettePhase.roundComplete;
  }

  /// Draws up to [desiredCount] unique dares, preferring:
  /// 1. Unused dares in [_category]
  /// 2. Used dares in [_category] (if the category deck ran dry)
  /// 3. Unused dares in other categories
  /// 4. Used dares in other categories
  List<DarePrompt> _drawUniqueOptions(int desiredCount) {
    final chosen = <DarePrompt>[];
    final chosenIds = <String>{};

    void takeFrom(Iterable<DarePrompt> candidates) {
      if (chosen.length >= desiredCount) return;
      final pool = candidates.where((d) => !chosenIds.contains(d.id)).toList()
        ..shuffle(_random);
      for (final dare in pool) {
        if (chosen.length >= desiredCount) break;
        chosen.add(dare);
        chosenIds.add(dare.id);
      }
    }

    // Prefer exact category (unused first, then recycled) before crossing categories.
    takeFrom(
      _allDares.where(
        (d) => d.category == _category && !_usedDareIds.contains(d.id),
      ),
    );
    takeFrom(
      _allDares.where(
        (d) => d.category == _category && _usedDareIds.contains(d.id),
      ),
    );
    takeFrom(
      _allDares.where(
        (d) => d.category != _category && !_usedDareIds.contains(d.id),
      ),
    );
    takeFrom(_allDares);

    return chosen;
  }

  /// Picks a single replacement dare for reroll, avoiding [excludingId] and
  /// recently used dares wherever alternatives exist.
  DarePrompt _drawSingleReplacement({required String excludingId}) {
    final preferredUnused = _allDares
        .where(
          (d) =>
              d.id != excludingId &&
              d.category == _category &&
              !_usedDareIds.contains(d.id),
        )
        .toList();
    if (preferredUnused.isNotEmpty) {
      return preferredUnused[_random.nextInt(preferredUnused.length)];
    }

    final preferredAny = _allDares
        .where((d) => d.id != excludingId && d.category == _category)
        .toList();
    if (preferredAny.isNotEmpty) {
      return preferredAny[_random.nextInt(preferredAny.length)];
    }

    final anyOther = _allDares.where((d) => d.id != excludingId).toList();
    if (anyOther.isNotEmpty) {
      return anyOther[_random.nextInt(anyOther.length)];
    }

    // Degenerate single-dare deck fallback.
    return _allDares.first;
  }
}
