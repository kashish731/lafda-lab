import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_games_app/domain/games/bottle_spin_math.dart';
import 'package:party_games_app/domain/games/dare_roulette_engine.dart';
import 'package:party_games_app/domain/games/deck_queue.dart';
import 'package:party_games_app/domain/games/impostor_engine.dart';
import 'package:party_games_app/domain/games/whos_that_engine.dart';
import 'package:party_games_app/domain/models/dare_category.dart';
import 'package:party_games_app/domain/models/group_reaction.dart';
import 'package:party_games_app/domain/models/party_mood.dart';
import 'package:party_games_app/domain/models/player.dart';
import 'package:party_games_app/domain/models/prompts.dart';

const _threePlayers = [
  Player(id: 'p1', nickname: 'Sam'),
  Player(id: 'p2', nickname: 'Priya'),
  Player(id: 'p3', nickname: 'Jo'),
];

const _fivePlayers = [
  ..._threePlayers,
  Player(id: 'p4', nickname: 'Ana'),
  Player(id: 'p5', nickname: 'Ben'),
];

List<Player> playersOf(int count) => [
  for (var i = 0; i < count; i++)
    Player(id: 'p$i', nickname: 'Player $i', avatarIndex: i % 8),
];

const _sampleWhosThatPrompts = [
  WhosThatPrompt(id: 'c1', mood: PartyMood.chill, text: 'Chill 1'),
  WhosThatPrompt(id: 'c2', mood: PartyMood.chill, text: 'Chill 2'),
  WhosThatPrompt(id: 'k1', mood: PartyMood.cheeky, text: 'Cheeky 1'),
  WhosThatPrompt(id: 'x1', mood: PartyMood.chaotic, text: 'Chaotic 1'),
];

const _sampleDares = [
  DarePrompt(id: 'd_ch_1', category: DareCategory.chill, text: 'Chill Dare 1'),
  DarePrompt(id: 'd_fn_1', category: DareCategory.funny, text: 'Funny Dare 1'),
  DarePrompt(
    id: 'd_fn_2',
    category: DareCategory.funny,
    text: 'Funny Dare 2',
    durationSeconds: 15,
  ),
  DarePrompt(id: 'd_fn_3', category: DareCategory.funny, text: 'Funny Dare 3'),
  DarePrompt(id: 'd_fn_4', category: DareCategory.funny, text: 'Funny Dare 4'),
  DarePrompt(
    id: 'd_ck_1',
    category: DareCategory.cheeky,
    text: 'Cheeky Dare 1',
  ),
  DarePrompt(
    id: 'd_ct_1',
    category: DareCategory.chaotic,
    text: 'Chaotic Dare 1',
  ),
  DarePrompt(
    id: 'd_ct_2',
    category: DareCategory.chaotic,
    text: 'Chaotic Dare 2',
  ),
  DarePrompt(
    id: 'd_ct_3',
    category: DareCategory.chaotic,
    text: 'Chaotic Dare 3',
  ),
];

const _samplePacks = [
  ImpostorPack(
    id: 'i1',
    mood: PartyMood.chill,
    category: 'Snacks',
    hint: 'Warm street food',
    secretWord: 'Shawarma',
    decoys: ['Burrito', 'Taco', 'Pizza', 'Noodles', 'Panini'],
  ),
  ImpostorPack(
    id: 'i2',
    mood: PartyMood.cheeky,
    category: 'Spots',
    hint: 'Weekend browse',
    secretWord: 'Flea Market',
    decoys: ['Bookshop', 'Bakery', 'Park', 'Gallery', 'Cinema'],
  ),
];

void main() {
  group('BottleSpinMath', () {
    test('target angle always aligns precisely with target player for 3..8 players', () {
      for (var count = 3; count <= 8; count++) {
        var currentAngle = 0.0;
        for (var target = 0; target < count; target++) {
          final nextAngle = BottleSpinMath.computeTargetAngle(
            currentAngle: currentAngle,
            targetPlayerIndex: target,
            playerCount: count,
            fullRotations: 5,
          );

          expect(
            nextAngle - currentAngle,
            greaterThanOrEqualTo(5 * fullCircleRadians),
          );

          final expectedAngle = BottleSpinMath.playerAngleForIndex(
            target,
            count,
          );
          final actualNormalised = BottleSpinMath.normaliseAngle(nextAngle);
          final angularDiff =
              (actualNormalised - expectedAngle).abs() % fullCircleRadians;
          expect(
            min(angularDiff, fullCircleRadians - angularDiff),
            lessThan(1e-9),
            reason: 'count=$count target=$target',
          );

          expect(
            BottleSpinMath.pointedPlayerIndex(nextAngle, count),
            target,
            reason: 'pointed index mismatch for count=$count target=$target',
          );

          currentAngle = nextAngle;
        }
      }
    });
  });

  group('DareCategory parsing', () {
    test('handles valid and invalid categories safely', () {
      expect(parseDareCategory('funny'), DareCategory.funny);
      expect(parseDareCategory(' CHAOTIC '), DareCategory.chaotic);
      expect(() => parseDareCategory('unknown'), throwsFormatException);

      expect(
        parseDareCategoryOrFallback('invalid', fallback: DareCategory.chill),
        DareCategory.chill,
      );
      expect(parseDareCategoryOrFallback(null), DareCategory.funny);
    });
  });

  group('DeckQueue', () {
    test('draws preferred mood items first, falls back, and reshuffles', () {
      final queue = DeckQueue(
        items: _sampleWhosThatPrompts,
        preferredMood: PartyMood.chill,
        random: Random(7),
      );

      final firstTwo = [queue.next(), queue.next()];
      expect(firstTwo.every((p) => p.mood == PartyMood.chill), isTrue);

      final nextTwo = [queue.next(), queue.next()];
      expect(nextTwo.every((p) => p.mood != PartyMood.chill), isTrue);

      final fifth = queue.next();
      expect(fifth.id, isNot(nextTwo.last.id));
    });
  });

  group('WhosThatEngine', () {
    test('runs rounds, supports prompt skip, tallies ties/winners, enforces '
        'privacy/state guards, and computes data-backed summary awards', () {
      final engine = WhosThatEngine(
        players: _threePlayers,
        prompts: _sampleWhosThatPrompts,
        mood: PartyMood.chill,
        totalRounds: 2,
        random: Random(1),
      );

      expect(engine.phase, WhosThatPhase.promptPreview);
      expect(engine.lockedVoteCount, 0);
      // Cannot reveal before voting completes.
      expect(() => engine.revealResults(), throwsStateError);
      expect(() => engine.startDefense(), throwsStateError);

      final initialPrompt = engine.currentPrompt;
      engine.skipPrompt();
      expect(engine.currentPrompt.id, isNot(initialPrompt.id));
      expect(engine.currentRound, 1);

      // Round 1: unanimous sweep for Priya (3 votes).
      engine.beginVoting();
      expect(() => engine.skipPrompt(), throwsStateError);
      for (var i = 0; i < _threePlayers.length; i++) {
        expect(engine.phase, WhosThatPhase.handoff);
        expect(engine.lockedVoteCount, i);
        engine.revealBallot();
        // Unknown candidate rejected.
        expect(() => engine.submitVote('unknown-id'), throwsArgumentError);
        engine.submitVote('p2');
      }

      expect(engine.phase, WhosThatPhase.readyToReveal);
      expect(engine.allVotesLocked, isTrue);
      expect(engine.lockedVoteCount, 3);
      // Cannot submit extra votes once voting is complete.
      expect(() => engine.submitVote('p1'), throwsStateError);

      engine.revealResults();
      expect(engine.phase, WhosThatPhase.roundReveal);
      expect(engine.latestRoundResult!.isTie, isFalse);
      expect(engine.latestRoundResult!.isUnanimous, isTrue);
      expect(engine.latestRoundResult!.winners.single.id, 'p2');

      // Optional defence phase + single reaction per round.
      expect(engine.canStartDefense, isTrue);
      engine.startDefense();
      expect(engine.phase, WhosThatPhase.defense);
      engine.submitReaction(WhosThatReaction.weKnewIt);
      expect(engine.canReactThisRound, isFalse);
      expect(
        () => engine.submitReaction(WhosThatReaction.iconic),
        throwsStateError,
      );
      engine.finishDefense();
      expect(engine.phase, WhosThatPhase.roundReveal);
      expect(engine.canStartDefense, isFalse);
      expect(() => engine.startDefense(), throwsStateError);

      // Round 2: 3-way tie (1 vote each).
      engine.advanceAfterReveal();
      expect(engine.currentRound, 2);
      expect(engine.lockedVoteCount, 0);
      engine.beginVoting();
      for (final targetId in ['p1', 'p2', 'p3']) {
        engine.revealBallot();
        engine.submitVote(targetId);
      }
      engine.revealResults();
      expect(engine.latestRoundResult!.isTie, isTrue);
      expect(engine.latestRoundResult!.isUnanimous, isFalse);
      expect(engine.latestRoundResult!.winners.length, 3);

      engine.advanceAfterReveal();
      expect(engine.phase, WhosThatPhase.gameOver);
      expect(engine.totalStandings.first.player.id, 'p2');
      expect(engine.totalStandings.first.votes, 4);

      final summary = engine.buildSummary();
      expect(summary.completedRounds, 2);
      expect(summary.totalVotesCast, 6);
      expect(summary.unanimousRounds, 1);
      expect(summary.tiedRounds, 1);
      expect(
        summary.awards.any(
          (a) => a.title == 'Main Character' && a.recipients.single.id == 'p2',
        ),
        isTrue,
      );
      expect(summary.awards.any((a) => a.title == 'Most Exposed'), isTrue);
      expect(
        summary.awards.any((a) => a.title == 'Certified Innocent'),
        isTrue,
      );
      expect(
        summary.awards.any((a) => a.title == 'Walking Plot Twist'),
        isTrue,
      );

      engine.playAgain();
      expect(engine.phase, WhosThatPhase.promptPreview);
      expect(engine.currentRound, 1);
      expect(engine.history, isEmpty);
    });
  });

  group('DareRouletteEngine (Spin the Bottle + Mystery Cards)', () {
    test('runs complete lifecycle: spin -> 3 unique mystery cards -> reroll -> '
        'skip -> next round -> accept -> complete -> reaction -> recap', () {
      final engine = DareRouletteEngine(
        players: _threePlayers,
        dares: _sampleDares,
        initialCategory: DareCategory.funny,
        random: Random(42),
      );

      // 1. Spin & lock out concurrent spin.
      final plan = engine.startSpin();
      expect(engine.phase, DareRoulettePhase.spinning);
      expect(() => engine.startSpin(), throwsStateError);
      expect(
        BottleSpinMath.pointedPlayerIndex(
          plan.targetAngle,
          _threePlayers.length,
        ),
        plan.targetPlayerIndex,
      );

      engine.completeSpin();
      expect(engine.phase, DareRoulettePhase.playerRevealed);
      expect(engine.selectedPlayer, plan.targetPlayer);

      // 2. Mystery card selection produces 3 unique dares in the active category.
      final options = engine.beginMysterySelection();
      expect(engine.phase, DareRoulettePhase.choosingMysteryCard);
      expect(options.length, 3);
      expect(options.map((d) => d.id).toSet().length, 3);
      expect(options.every((d) => d.category == DareCategory.funny), isTrue);

      // Out-of-range card index throws.
      expect(() => engine.selectMysteryCard(3), throwsRangeError);

      final chosenDare = engine.selectMysteryCard(1);
      expect(chosenDare, options[1]);
      expect(engine.phase, DareRoulettePhase.dareRevealed);
      // Duplicate mystery selection is rejected.
      expect(() => engine.selectMysteryCard(0), throwsStateError);

      // 3. Reroll swaps dare once for the SAME player and avoids repeating.
      final chosenPlayer = engine.selectedPlayer!;
      expect(engine.canReroll, isTrue);
      final rerolled = engine.rerollDare();
      expect(engine.selectedPlayer, chosenPlayer);
      expect(rerolled.id, isNot(chosenDare.id));
      expect(engine.canReroll, isFalse);
      expect(() => engine.rerollDare(), throwsStateError);

      // 4. Skip does not end the game.
      engine.skipDare();
      expect(engine.phase, DareRoulettePhase.roundComplete);
      expect(engine.skippedCount, 1);
      expect(engine.acceptedCount, 0);

      engine.nextRound();
      expect(engine.phase, DareRoulettePhase.readyToSpin);
      expect(engine.roundNumber, 2);

      // 5. Round 2: switch category, accept, complete, and submit group reaction.
      engine.setCategory(DareCategory.chaotic);
      engine.startSpin();
      engine.completeSpin();
      final chaoticOptions = engine.beginMysterySelection();
      expect(chaoticOptions.length, 3);
      expect(
        chaoticOptions.every((d) => d.category == DareCategory.chaotic),
        isTrue,
      );
      engine.selectMysteryCard(0);

      engine.acceptDare();
      expect(engine.phase, DareRoulettePhase.challengeInProgress);
      // Duplicate accept rejected.
      expect(() => engine.acceptDare(), throwsStateError);

      engine.completeChallenge();
      expect(engine.phase, DareRoulettePhase.groupReaction);
      engine.submitReaction(GroupReaction.iconic);

      expect(engine.phase, DareRoulettePhase.roundComplete);
      expect(engine.acceptedCount, 1);
      expect(engine.reactionCount(GroupReaction.iconic), 1);
      expect(engine.latestRecord!.reaction, GroupReaction.iconic);

      engine.finishGame();
      expect(engine.phase, DareRoulettePhase.gameOver);
    });

    test('avoids recently used dares in subsequent mystery card draws', () {
      final engine = DareRouletteEngine(
        players: _threePlayers,
        dares: _sampleDares,
        initialCategory: DareCategory.funny,
        random: Random(11),
      );

      // Round 1 uses 1 of the 4 funny dares.
      engine.startSpin();
      engine.completeSpin();
      engine.beginMysterySelection();
      final usedInRound1 = engine.selectMysteryCard(0);
      engine.acceptDare();
      engine.completeChallenge();
      engine.skipReaction();
      engine.nextRound();

      // Round 2 should draw the remaining 3 unused funny dares first (excluding usedInRound1).
      engine.startSpin();
      engine.completeSpin();
      final round2Options = engine.beginMysterySelection();
      expect(round2Options.length, 3);
      expect(
        round2Options.any((d) => d.id == usedInRound1.id),
        isFalse,
        reason: 'Recently used dare should be avoided when 3 unused exist',
      );
    });

    test(
      'handles insufficient deck size (< 3 dares) safely without crashing',
      () {
        const tinyDeck = [
          DarePrompt(
            id: 'only_1',
            category: DareCategory.chill,
            text: 'Solo 1',
          ),
          DarePrompt(
            id: 'only_2',
            category: DareCategory.chill,
            text: 'Solo 2',
          ),
        ];
        final engine = DareRouletteEngine(
          players: _threePlayers,
          dares: tinyDeck,
          initialCategory: DareCategory.chill,
          random: Random(1),
        );

        engine.startSpin();
        engine.completeSpin();
        final options = engine.beginMysterySelection();
        expect(options.length, 2);
        expect(options.map((d) => d.id).toSet().length, 2);

        final picked = engine.selectMysteryCard(0);
        final rerolled = engine.rerollDare();
        expect(rerolled.id, isNot(picked.id));
      },
    );

    test('random selection covers all active seats for 3..8 players', () {
      for (var count = 3; count <= 8; count++) {
        final players = playersOf(count);
        final engine = DareRouletteEngine(
          players: players,
          dares: _sampleDares,
          initialCategory: DareCategory.chill,
          random: Random(99 + count),
        );

        final hitIndices = <int>{};
        for (var spin = 0; spin < 80; spin++) {
          final plan = engine.startSpin();
          expect(plan.targetPlayerIndex, inInclusiveRange(0, count - 1));
          expect(plan.targetPlayer, players[plan.targetPlayerIndex]);
          expect(
            BottleSpinMath.pointedPlayerIndex(plan.targetAngle, count),
            plan.targetPlayerIndex,
          );
          hitIndices.add(plan.targetPlayerIndex);

          engine.completeSpin();
          engine.beginMysterySelection();
          engine.selectMysteryCard(0);
          engine.acceptDare();
          engine.completeChallenge();
          engine.skipReaction();
          engine.nextRound();
        }
        expect(hitIndices.length, count, reason: 'count=$count');
      }
    });
  });

  group('ImpostorEngine', () {
    test('tunes clue laps for 3–4 vs 5+ players and conceals secrets', () {
      final threePlayerEngine = ImpostorEngine(
        players: _threePlayers,
        packs: _samplePacks,
        mood: PartyMood.chill,
        random: Random(3),
      );
      final fivePlayerEngine = ImpostorEngine(
        players: _fivePlayers,
        packs: _samplePacks,
        mood: PartyMood.chill,
        random: Random(3),
      );

      expect(threePlayerEngine.recommendedClueLaps, 2);
      expect(fivePlayerEngine.recommendedClueLaps, 1);
      expect(() => threePlayerEngine.revealedImpostor, throwsStateError);
      expect(() => threePlayerEngine.visibleSecretWord, throwsStateError);
    });

    test('caught impostor can steal win by guessing secretWord or lose on wrong guess', () {
      final engine = ImpostorEngine(
        players: _threePlayers,
        packs: _samplePacks,
        mood: PartyMood.chill,
        random: Random(10),
      );

      String? impostorId;
      String? secretWord;

      for (var i = 0; i < _threePlayers.length; i++) {
        engine.revealRole();
        if (engine.isCurrentDealPlayerImpostor) {
          impostorId = engine.currentDealPlayer.id;
          expect(engine.impostorHint, isNotEmpty);
          expect(() => engine.visibleSecretWord, throwsStateError);
        } else {
          secretWord = engine.visibleSecretWord;
        }
        engine.hideRoleAndAdvance();
      }

      expect(impostorId, isNotNull);
      expect(secretWord, isNotNull);
      expect(engine.phase, ImpostorPhase.clueDiscussion);

      engine.beginVoting();
      for (final voter in _threePlayers) {
        engine.revealBallot();
        expect(() => engine.submitVote(voter.id), throwsArgumentError);

        if (voter.id == impostorId) {
          engine.submitVote(engine.eligibleSuspects.first.id);
        } else {
          engine.submitVote(impostorId!);
        }
      }

      engine.revealVoteOutcome();
      expect(engine.phase, ImpostorPhase.impostorGuess);
      expect(engine.revealedImpostor.id, impostorId);
      expect(engine.wordChoices, contains(secretWord));

      engine.submitImpostorGuess(secretWord!);
      expect(engine.phase, ImpostorPhase.roundResult);
      expect(engine.outcome, ImpostorOutcome.impostorGuessedWord);
    });

    test('split 1-1-1 vote lets impostor escape', () {
      final engine = ImpostorEngine(
        players: _threePlayers,
        packs: _samplePacks,
        mood: PartyMood.chill,
        random: Random(5),
      );

      for (var i = 0; i < _threePlayers.length; i++) {
        engine.revealRole();
        engine.hideRoleAndAdvance();
      }

      engine.beginVoting();
      const targets = ['p2', 'p3', 'p1'];
      for (var i = 0; i < 3; i++) {
        engine.revealBallot();
        engine.submitVote(targets[i]);
      }

      engine.revealVoteOutcome();
      expect(engine.phase, ImpostorPhase.roundResult);
      expect(engine.wasTieVote, isTrue);
      expect(engine.outcome, ImpostorOutcome.impostorEscaped);
      expect(engine.latestRecord, isNotNull);
      expect(engine.latestRecord!.didImpostorWin, isTrue);
    });

    test('tracks clockwise clue laps (2 for 3–4p, 1 for 5p+), transitions to '
        'discussion, and rejects invalid/duplicate actions', () {
      final engine3 = ImpostorEngine(
        players: _threePlayers,
        packs: _samplePacks,
        mood: PartyMood.chill,
        random: Random(7),
      );
      final engine5 = ImpostorEngine(
        players: _fivePlayers,
        packs: _samplePacks,
        mood: PartyMood.chill,
        random: Random(7),
      );

      expect(engine3.totalClueTurns, 6);
      expect(engine5.totalClueTurns, 5);
      expect(engine3.clueSpeakerOrder.first, engine3.startingSpeaker);
      expect(engine3.clueSpeakerOrder.length, 3);

      // Cannot record clues or begin voting during role deal.
      expect(() => engine3.recordClueTurn(), throwsStateError);
      expect(() => engine3.beginVoting(), throwsStateError);
      expect(() => engine3.startNextRound(), throwsStateError);

      for (var i = 0; i < 3; i++) {
        engine3.revealRole();
        engine3.hideRoleAndAdvance();
      }
      expect(engine3.phase, ImpostorPhase.clueDiscussion);

      // Complete all 6 clue turns across 2 laps.
      for (var turn = 0; turn < 6; turn++) {
        final expectedLap = turn < 3 ? 1 : 2;
        expect(engine3.currentClueLap, expectedLap);
        final speaker = engine3.currentSpeaker!;
        expect(speaker, engine3.clueSpeakerOrder[turn % 3]);
        engine3.recordClueTurn(note: 'Clue $turn');
      }

      // Auto-transitions to discussion after final clue turn; rejects extras.
      expect(engine3.allCluesGiven, isTrue);
      expect(engine3.phase, ImpostorPhase.discussion);
      expect(engine3.completedClueTurns.length, 6);
      expect(() => engine3.recordClueTurn(), throwsStateError);

      // Begin voting from discussion and verify lockedVoteCount + guards.
      engine3.beginVoting();
      expect(engine3.lockedVoteCount, 0);
      expect(engine3.allVotesLocked, isFalse);
      expect(() => engine3.revealAccusation(), throwsStateError);

      for (var i = 0; i < 3; i++) {
        engine3.revealBallot();
        final voter = engine3.currentVoter;
        expect(() => engine3.submitVote(voter.id), throwsArgumentError);
        expect(() => engine3.submitVote('unknown-id'), throwsArgumentError);
        engine3.submitVote(engine3.eligibleSuspects.first.id);
        expect(engine3.lockedVoteCount, i + 1);
      }
      expect(engine3.allVotesLocked, isTrue);
      expect(engine3.phase, ImpostorPhase.readyToReveal);
      expect(() => engine3.submitVote('p1'), throwsStateError);
    });

    test('two-beat accusation reveal conceals identity until unmask, enforces '
        '6-word guess validation, and builds real round awards', () {
      final engine = ImpostorEngine(
        players: _threePlayers,
        packs: _samplePacks,
        mood: PartyMood.chill,
        random: Random(10),
      );

      String? impostorId;
      String? secretWord;
      for (var i = 0; i < 3; i++) {
        engine.revealRole();
        if (engine.isCurrentDealPlayerImpostor) {
          impostorId = engine.currentDealPlayer.id;
        } else {
          secretWord = engine.visibleSecretWord;
        }
        engine.hideRoleAndAdvance();
      }

      engine.beginVoting();
      for (final voter in _threePlayers) {
        engine.revealBallot();
        if (voter.id == impostorId) {
          engine.submitVote(engine.eligibleSuspects.first.id);
        } else {
          engine.submitVote(impostorId!);
        }
      }

      // Beat 1: accusation reveal exposes tallies, NOT impostor or secret word.
      engine.revealAccusation();
      expect(engine.phase, ImpostorPhase.accusationReveal);
      expect(engine.accusedPlayers.map((p) => p.id), [impostorId]);
      expect(() => engine.revealedImpostor, throwsStateError);
      expect(() => engine.visibleSecretWord, throwsStateError);

      // Beat 2: unmask enters 6-word final guess.
      engine.proceedFromAccusation();
      expect(engine.phase, ImpostorPhase.impostorGuess);
      expect(engine.revealedImpostor.id, impostorId);
      expect(engine.wordChoices.length, 6);
      expect(engine.wordChoices.toSet().length, 6);
      expect(engine.wordChoices, contains(secretWord));
      expect(() => engine.visibleSecretWord, throwsStateError);
      expect(
        () => engine.submitImpostorGuess('NotAnOption'),
        throwsArgumentError,
      );

      // Wrong guess -> crew wins + Eagle-Eyed Crew award.
      final wrongWord = engine.wordChoices.firstWhere((w) => w != secretWord);
      engine.submitImpostorGuess(wrongWord);
      expect(engine.phase, ImpostorPhase.roundResult);
      expect(engine.outcome, ImpostorOutcome.crewCaughtImpostor);
      expect(engine.visibleSecretWord, secretWord);
      expect(engine.roundHistory.length, 1);
      expect(
        engine.latestRecord!.awards.any((a) => a.title == 'Eagle-Eyed Crew'),
        isTrue,
      );

      // Start next round increments roundNumber and resets state cleanly.
      engine.startNextRound();
      expect(engine.roundNumber, 2);
      expect(engine.phase, ImpostorPhase.roleHandoff);
      expect(engine.lockedVoteCount, 0);
      expect(engine.completedClueTurns, isEmpty);
    });

    test('tracks clockwise clue laps (2 for 3–4p, 1 for 5p+), transitions to '
        'discussion, and rejects invalid/duplicate actions', () {
      final engine3 = ImpostorEngine(
        players: _threePlayers,
        packs: _samplePacks,
        mood: PartyMood.chill,
        random: Random(7),
      );
      final engine5 = ImpostorEngine(
        players: _fivePlayers,
        packs: _samplePacks,
        mood: PartyMood.chill,
        random: Random(7),
      );

      expect(engine3.totalClueTurns, 6);
      expect(engine5.totalClueTurns, 5);
      expect(engine3.clueSpeakerOrder.first, engine3.startingSpeaker);
      expect(engine3.clueSpeakerOrder.length, 3);

      // Cannot record clues or begin voting during role deal.
      expect(() => engine3.recordClueTurn(), throwsStateError);
      expect(() => engine3.beginVoting(), throwsStateError);
      expect(() => engine3.startNextRound(), throwsStateError);

      for (var i = 0; i < 3; i++) {
        engine3.revealRole();
        engine3.hideRoleAndAdvance();
      }
      expect(engine3.phase, ImpostorPhase.clueDiscussion);

      // Complete all 6 clue turns across 2 laps.
      for (var turn = 0; turn < 6; turn++) {
        final expectedLap = turn < 3 ? 1 : 2;
        expect(engine3.currentClueLap, expectedLap);
        final speaker = engine3.currentSpeaker!;
        expect(speaker, engine3.clueSpeakerOrder[turn % 3]);
        engine3.recordClueTurn(note: 'Clue $turn');
      }

      // Auto-transitions to discussion after final clue turn; rejects extras.
      expect(engine3.allCluesGiven, isTrue);
      expect(engine3.phase, ImpostorPhase.discussion);
      expect(engine3.completedClueTurns.length, 6);
      expect(() => engine3.recordClueTurn(), throwsStateError);

      // Begin voting from discussion and verify lockedVoteCount + guards.
      engine3.beginVoting();
      expect(engine3.lockedVoteCount, 0);
      expect(engine3.allVotesLocked, isFalse);
      expect(() => engine3.revealAccusation(), throwsStateError);

      for (var i = 0; i < 3; i++) {
        engine3.revealBallot();
        final voter = engine3.currentVoter;
        expect(() => engine3.submitVote(voter.id), throwsArgumentError);
        expect(() => engine3.submitVote('unknown-id'), throwsArgumentError);
        engine3.submitVote(engine3.eligibleSuspects.first.id);
        expect(engine3.lockedVoteCount, i + 1);
      }
      expect(engine3.allVotesLocked, isTrue);
      expect(engine3.phase, ImpostorPhase.readyToReveal);
      expect(() => engine3.submitVote('p1'), throwsStateError);
    });

    test('two-beat accusation reveal conceals identity until unmask, enforces '
        '6-word guess validation, and builds real round awards', () {
      final engine = ImpostorEngine(
        players: _threePlayers,
        packs: _samplePacks,
        mood: PartyMood.chill,
        random: Random(10),
      );

      String? impostorId;
      String? secretWord;
      for (var i = 0; i < 3; i++) {
        engine.revealRole();
        if (engine.isCurrentDealPlayerImpostor) {
          impostorId = engine.currentDealPlayer.id;
        } else {
          secretWord = engine.visibleSecretWord;
        }
        engine.hideRoleAndAdvance();
      }

      engine.beginVoting();
      for (final voter in _threePlayers) {
        engine.revealBallot();
        if (voter.id == impostorId) {
          engine.submitVote(engine.eligibleSuspects.first.id);
        } else {
          engine.submitVote(impostorId!);
        }
      }

      // Beat 1: accusation reveal exposes tallies, NOT impostor or secret word.
      engine.revealAccusation();
      expect(engine.phase, ImpostorPhase.accusationReveal);
      expect(engine.accusedPlayers.map((p) => p.id), [impostorId]);
      expect(() => engine.revealedImpostor, throwsStateError);
      expect(() => engine.visibleSecretWord, throwsStateError);

      // Beat 2: unmask enters 6-word final guess.
      engine.proceedFromAccusation();
      expect(engine.phase, ImpostorPhase.impostorGuess);
      expect(engine.revealedImpostor.id, impostorId);
      expect(engine.wordChoices.length, 6);
      expect(engine.wordChoices.toSet().length, 6);
      expect(engine.wordChoices, contains(secretWord));
      expect(() => engine.visibleSecretWord, throwsStateError);
      expect(
        () => engine.submitImpostorGuess('NotAnOption'),
        throwsArgumentError,
      );

      // Wrong guess -> crew wins + Eagle-Eyed Crew award.
      final wrongWord = engine.wordChoices.firstWhere((w) => w != secretWord);
      engine.submitImpostorGuess(wrongWord);
      expect(engine.phase, ImpostorPhase.roundResult);
      expect(engine.outcome, ImpostorOutcome.crewCaughtImpostor);
      expect(engine.visibleSecretWord, secretWord);
      expect(engine.roundHistory.length, 1);
      expect(
        engine.latestRecord!.awards.any((a) => a.title == 'Eagle-Eyed Crew'),
        isTrue,
      );

      // Start next round increments roundNumber and resets state cleanly.
      engine.startNextRound();
      expect(engine.roundNumber, 2);
      expect(engine.phase, ImpostorPhase.roleHandoff);
      expect(engine.lockedVoteCount, 0);
      expect(engine.completedClueTurns, isEmpty);
    });
  });
}
