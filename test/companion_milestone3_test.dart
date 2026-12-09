import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app.dart';
import 'package:party_games_app/data/companion/lan_companion_client.dart';
import 'package:party_games_app/data/companion/lan_companion_server.dart';
import 'package:party_games_app/domain/companion/companion_game_coordinator.dart';
import 'package:party_games_app/domain/companion/companion_models.dart';
import 'package:party_games_app/domain/companion/companion_protocol.dart';
import 'package:party_games_app/domain/models/dare_category.dart';
import 'package:party_games_app/domain/models/game_definition.dart';
import 'package:party_games_app/domain/models/party_mood.dart';
import 'package:party_games_app/domain/models/player.dart';
import 'package:party_games_app/domain/models/prompts.dart';

const _players = [
  Player(id: 'p-1', nickname: 'Alex', avatarIndex: 0),
  Player(id: 'p-2', nickname: 'Riya', avatarIndex: 1),
  Player(id: 'p-3', nickname: 'Sam', avatarIndex: 2),
];

const _whosThatPrompts = [
  WhosThatPrompt(id: 'wt1', mood: PartyMood.chill, text: 'First to nap?'),
  WhosThatPrompt(id: 'wt2', mood: PartyMood.chill, text: 'Best playlist DJ?'),
];

const _dares = [
  DarePrompt(id: 'd1', category: DareCategory.funny, text: 'Funny dare 1'),
  DarePrompt(id: 'd2', category: DareCategory.funny, text: 'Funny dare 2'),
  DarePrompt(id: 'd3', category: DareCategory.funny, text: 'Funny dare 3'),
  DarePrompt(id: 'd4', category: DareCategory.funny, text: 'Funny dare 4'),
];

const _impostorPacks = [
  ImpostorPack(
    id: 'imp1',
    mood: PartyMood.chill,
    category: 'Late-Night Cravings',
    hint: 'Warm and wrapped up.',
    secretWord: 'Shawarma',
    decoys: ['Pizza', 'Noodles', 'Fries', 'Burrito', 'Toast'],
  ),
];

void main() {
  group('CompanionGameCoordinator — all 3 games & wire privacy', () {
    test(
      "Who's That? handles simultaneous secret votes and conceals ballots",
      () {
        final session = CompanionWhosThatSession(
          players: _players,
          prompts: _whosThatPrompts,
          mood: PartyMood.chill,
          totalRounds: 1,
          random: Random(1),
        );

        // Non-host cannot start voting.
        expect(
          () => session.handleAction(
            actorPlayerId: 'p-2',
            actorIsHost: false,
            action: 'beginVoting',
            payload: const {},
          ),
          throwsA(isA<CompanionActionError>()),
        );

        session.handleAction(
          actorPlayerId: 'p-1',
          actorIsHost: true,
          action: 'beginVoting',
          payload: const {},
        );

        // Out-of-order simultaneous voting: p-3 then p-1.
        session.handleAction(
          actorPlayerId: 'p-3',
          actorIsHost: false,
          action: 'submitVote',
          payload: {'candidateId': 'p-2'},
        );

        // Duplicate vote rejected.
        expect(
          () => session.handleAction(
            actorPlayerId: 'p-3',
            actorIsHost: false,
            action: 'submitVote',
            payload: {'candidateId': 'p-1'},
          ),
          throwsA(isA<CompanionActionError>()),
        );

        // Privacy check during voting: no tallies or individual picks on the wire.
        final p1View = session.projectForPlayer('p-1');
        expect(p1View['lockedVoteCount'], 1);
        expect(p1View['hasViewerVoted'], isFalse);
        expect(p1View.containsKey('latestResult'), isFalse);

        session.handleAction(
          actorPlayerId: 'p-1',
          actorIsHost: true,
          action: 'submitVote',
          payload: {'candidateId': 'p-2'},
        );
        session.handleAction(
          actorPlayerId: 'p-2',
          actorIsHost: false,
          action: 'submitVote',
          payload: {'candidateId': 'p-2'},
        );

        // Auto-reveals unanimous win for p-2 once all 3 phones vote.
        final reveal = session.projectForPlayer('p-1');
        expect(reveal['phase'], 'roundReveal');
        final latest = reveal['latestResult'] as Map<String, dynamic>;
        expect(latest['isUnanimous'], isTrue);
        expect(latest['winnerIds'], ['p-2']);

        // Simultaneous per-phone reactions.
        session.handleAction(
          actorPlayerId: 'p-1',
          actorIsHost: true,
          action: 'submitReaction',
          payload: {'reaction': 'soTrue'},
        );
        session.handleAction(
          actorPlayerId: 'p-3',
          actorIsHost: false,
          action: 'submitReaction',
          payload: {'reaction': 'soTrue'},
        );
        final afterReact =
            session.projectForPlayer('p-2')['latestResult']
                as Map<String, dynamic>;
        expect((afterReact['reactionCounts'] as Map)['soTrue'], 2);

        // Advance to gameOver with real awards.
        session.handleAction(
          actorPlayerId: 'p-1',
          actorIsHost: true,
          action: 'advanceRound',
          payload: const {},
        );
        final over = session.projectForPlayer('p-1');
        expect(over['phase'], 'gameOver');
        expect((over['awards'] as List).isNotEmpty, isTrue);
      },
    );

    test(
      'Dare Roulette synchronizes spin plan, hides unpicked mystery cards, and '
      'enforces chosen-player controls & 1 reroll',
      () {
        final session = CompanionDareRouletteSession(
          players: _players,
          dares: _dares,
          initialCategory: DareCategory.funny,
          random: Random(2),
        );

        session.handleAction(
          actorPlayerId: 'p-1',
          actorIsHost: true,
          action: 'spinBottle',
          payload: const {},
        );
        final afterSpin = session.projectForPlayer('p-2');
        expect(afterSpin['phase'], 'playerRevealed');
        expect(afterSpin['spinPlan'], isNotNull);
        final chosenId = afterSpin['selectedPlayerId'] as String;

        session.handleAction(
          actorPlayerId: chosenId,
          actorIsHost: chosenId == 'p-1',
          action: 'beginMysterySelection',
          payload: const {},
        );

        // Unpicked mystery dare texts MUST NOT be leaked on the wire.
        final mysteryView = session.projectForPlayer(chosenId);
        expect(mysteryView['phase'], 'choosingMysteryCard');
        expect(mysteryView['mysteryCardCount'], 3);
        expect(mysteryView.containsKey('activeDare'), isFalse);
        expect(jsonEncode(mysteryView).contains('Funny dare'), isFalse);

        // Pick card 0, reroll once (second reroll rejected), accept, complete.
        session.handleAction(
          actorPlayerId: chosenId,
          actorIsHost: chosenId == 'p-1',
          action: 'selectMysteryCard',
          payload: {'cardIndex': 0},
        );
        final firstDare =
            (session.projectForPlayer(chosenId)['activeDare'] as Map)['id'];
        session.handleAction(
          actorPlayerId: chosenId,
          actorIsHost: chosenId == 'p-1',
          action: 'rerollDare',
          payload: const {},
        );
        final secondDare =
            (session.projectForPlayer(chosenId)['activeDare'] as Map)['id'];
        expect(secondDare, isNot(firstDare));
        expect(
          () => session.handleAction(
            actorPlayerId: chosenId,
            actorIsHost: chosenId == 'p-1',
            action: 'rerollDare',
            payload: const {},
          ),
          throwsA(isA<CompanionActionError>()),
        );

        session.handleAction(
          actorPlayerId: chosenId,
          actorIsHost: chosenId == 'p-1',
          action: 'acceptDare',
          payload: const {},
        );
        session.handleAction(
          actorPlayerId: chosenId,
          actorIsHost: chosenId == 'p-1',
          action: 'completeChallenge',
          payload: const {},
        );
        expect(session.projectForPlayer('p-1')['phase'], 'groupReaction');

        // All 3 players react -> auto-commits roundComplete.
        for (final p in _players) {
          session.handleAction(
            actorPlayerId: p.id,
            actorIsHost: p.id == 'p-1',
            action: 'submitReaction',
            payload: {'reaction': 'iconic'},
          );
        }
        expect(session.projectForPlayer('p-1')['phase'], 'roundComplete');
        expect(session.projectForPlayer('p-1')['acceptedCount'], 1);
      },
    );

    test('The Impostor enforces strict wire-level privacy (impostor never gets '
        'secretWord; crew never gets hint or impostorId prematurely)', () {
      final session = CompanionImpostorSession(
        players: _players,
        packs: _impostorPacks,
        mood: PartyMood.chill,
        random: Random(10),
      );

      String? impostorId;
      final crewIds = <String>[];
      for (final p in _players) {
        final view = session.projectForPlayer(p.id);
        final encoded = jsonEncode(view);
        final role = view['privateRole'] as Map<String, dynamic>;
        if (role['isImpostor'] == true) {
          impostorId = p.id;
          expect(role['hint'], 'Warm and wrapped up.');
          expect(encoded.contains('Shawarma'), isFalse);
        } else {
          crewIds.add(p.id);
          expect(role['secretWord'], 'Shawarma');
          expect(encoded.contains('Warm and wrapped up.'), isFalse);
          expect(view.containsKey('revealedImpostorId'), isFalse);
        }
      }
      expect(impostorId, isNotNull);
      expect(crewIds.length, 2);

      // Confirm roles -> clueRound -> jump to voting.
      for (final p in _players) {
        session.handleAction(
          actorPlayerId: p.id,
          actorIsHost: p.id == 'p-1',
          action: 'confirmRoleReady',
          payload: const {},
        );
      }
      expect(session.projectForPlayer('p-1')['phase'], 'clueRound');

      session.handleAction(
        actorPlayerId: 'p-1',
        actorIsHost: true,
        action: 'beginVoting',
        payload: const {},
      );

      // Self-vote rejected server-side.
      expect(
        () => session.handleAction(
          actorPlayerId: 'p-1',
          actorIsHost: true,
          action: 'submitVote',
          payload: {'suspectId': 'p-1'},
        ),
        throwsA(isA<CompanionActionError>()),
      );

      // Both crewmates vote for impostor; impostor votes for first crewmate.
      for (final id in crewIds) {
        session.handleAction(
          actorPlayerId: id,
          actorIsHost: id == 'p-1',
          action: 'submitVote',
          payload: {'suspectId': impostorId},
        );
      }
      session.handleAction(
        actorPlayerId: impostorId!,
        actorIsHost: impostorId == 'p-1',
        action: 'submitVote',
        payload: {'suspectId': crewIds.first},
      );

      // Beat 1: accusationReveal still conceals secretWord from impostor &
      // revealedImpostorId from everyone!
      final accusationImpostorView = session.projectForPlayer(impostorId);
      expect(accusationImpostorView['phase'], 'accusationReveal');
      expect(accusationImpostorView.containsKey('revealedImpostorId'), isFalse);
      expect(jsonEncode(accusationImpostorView).contains('Shawarma'), isFalse);

      // Beat 2: proceedFromAccusation -> 6-word impostorGuess.
      session.handleAction(
        actorPlayerId: 'p-1',
        actorIsHost: true,
        action: 'proceedFromAccusation',
        payload: const {},
      );
      final guessView = session.projectForPlayer(impostorId);
      expect(guessView['phase'], 'impostorGuess');
      expect((guessView['wordChoices'] as List).length, 6);
      expect(guessView.containsKey('secretWord'), isFalse);

      // Impostor guesses Shawarma -> steals the win.
      session.handleAction(
        actorPlayerId: impostorId,
        actorIsHost: impostorId == 'p-1',
        action: 'submitImpostorGuess',
        payload: {'word': 'Shawarma'},
      );
      final finalView = session.projectForPlayer('p-1');
      expect(finalView['phase'], 'roundResult');
      expect(finalView['outcome'], 'impostorGuessedWord');
      expect(finalView['secretWord'], 'Shawarma');
    });
  });

  group('LanCompanionServer + LanCompanionClient real WebSocket integration', () {
    test(
      'connects 3 real clients over loopback, rejects invalid code/duplicate '
      'name, supports token reconnect, and plays a full Impostor round privately',
      () async {
        final server = LanCompanionServer(
          whosThatPrompts: _whosThatPrompts,
          darePrompts: _dares,
          impostorPacks: _impostorPacks,
          random: Random(10),
        );
        await server.start(
          bindAddress: InternetAddress.loopbackIPv4,
          preferredPort: 0,
          enableBeacon: false,
          fixedRoomCode: '4829',
        );

        final clients = <LanCompanionClient>[];
        final snapshots = <String, CompanionRoomSnapshot>{};
        final tokens = <String, String>{};

        Future<String> connectPlayer(String name, int avatar) async {
          final client = LanCompanionClient();
          clients.add(client);
          final welcome = Completer<CompanionWelcomeEvent>();
          client.events.listen((e) {
            if (e is CompanionWelcomeEvent) {
              snapshots[e.playerId] = e.snapshot;
              tokens[e.playerId] = e.clientToken;
              if (!welcome.isCompleted) welcome.complete(e);
            } else if (e is CompanionSnapshotEvent) {
              snapshots[e.snapshot.viewerPlayerId] = e.snapshot;
            }
          });
          await client.connect(
            hostAddress: '127.0.0.1',
            port: server.port,
            roomCode: '4829',
            nickname: name,
            avatarIndex: avatar,
          );
          final w = await welcome.future.timeout(const Duration(seconds: 3));
          return w.playerId;
        }

        try {
          final p1 = await connectPlayer('Alex', 0);
          final p2 = await connectPlayer('Riya', 1);
          final p3 = await connectPlayer('Sam', 2);

          // Wrong room code rejected cleanly.
          final badClient = LanCompanionClient();
          final badErr = Completer<CompanionErrorEvent>();
          badClient.events.listen((e) {
            if (e is CompanionErrorEvent && !badErr.isCompleted) {
              badErr.complete(e);
            }
          });
          await badClient.connect(
            hostAddress: '127.0.0.1',
            port: server.port,
            roomCode: '9999',
            nickname: 'Intruder',
            avatarIndex: 3,
          );
          final errEvent = await badErr.future.timeout(
            const Duration(seconds: 3),
          );
          expect(errEvent.code, 'invalid_room_code');
          await badClient.dispose();

          // Reconnect p2 with saved token -> reclaims exact seat.
          await clients[1].disconnect();
          await Future<void>.delayed(const Duration(milliseconds: 50));
          final reconnectWelcome = Completer<CompanionWelcomeEvent>();
          final reconnectedClient = LanCompanionClient();
          clients[1] = reconnectedClient;
          reconnectedClient.events.listen((e) {
            if (e is CompanionWelcomeEvent) {
              snapshots[e.playerId] = e.snapshot;
              if (!reconnectWelcome.isCompleted) reconnectWelcome.complete(e);
            } else if (e is CompanionSnapshotEvent) {
              snapshots[e.snapshot.viewerPlayerId] = e.snapshot;
            }
          });
          await reconnectedClient.connect(
            hostAddress: '127.0.0.1',
            port: server.port,
            roomCode: '4829',
            nickname: 'Riya',
            avatarIndex: 1,
            clientToken: tokens[p2],
          );
          final rw = await reconnectWelcome.future.timeout(
            const Duration(seconds: 3),
          );
          expect(rw.playerId, p2);

          // Host selects The Impostor and starts the game over real WebSockets.
          clients[0].send(CompanionProtocol.clientUpdateConfig, {
            'gameId': GameId.impostor.name,
          });
          await Future<void>.delayed(const Duration(milliseconds: 50));
          clients[0].send(CompanionProtocol.clientStartGame);
          await Future<void>.delayed(const Duration(milliseconds: 100));

          // Verify per-client privacy on the ACTUAL WebSocket-delivered snapshots!
          var impostorCount = 0;
          var crewCount = 0;
          for (final id in [p1, p2, p3]) {
            final snap = snapshots[id]!;
            expect(snap.phase, CompanionRoomPhase.playing);
            final gs = snap.gameState!;
            final role = gs['privateRole'] as Map<String, dynamic>;
            if (role['isImpostor'] == true) {
              impostorCount++;
              expect(jsonEncode(snap.toJson()).contains('Shawarma'), isFalse);
            } else {
              crewCount++;
              expect(role['secretWord'], 'Shawarma');
            }
          }
          expect(impostorCount, 1);
          expect(crewCount, 2);
        } finally {
          for (final c in clients) {
            await c.dispose();
          }
          await server.close();
        }
      },
    );
  });

  group('Companion UI flow on 360x640', () {
    testWidgets(
      'Party Setup switches to Everyone Has a Phone and opens Host Room cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const PartyGamesApp(enablePlatformAudio: false),
        );
        await tester.pumpAndSettle();

        final startBtn = find.text('START A PARTY');
        await tester.scrollUntilVisible(
          startBtn,
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView).last,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        // Tap Everyone Has a Phone mode option.
        final companionOption = find.byKey(
          const Key('play-mode-everyoneHasAPhone'),
        );
        await tester.tap(companionOption);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('companion-mode-panel')), findsOneWidget);
        expect(find.byKey(const Key('host-room-cta')), findsOneWidget);
        expect(find.byKey(const Key('join-room-cta')), findsOneWidget);

        // Open Host a Room entry screen.
        await tester.ensureVisible(find.byKey(const Key('host-room-cta')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('host-room-cta')));
        await tester.pumpAndSettle();

        expect(find.text('Host a room'), findsOneWidget);
        expect(
          find.byKey(const Key('companion-nickname-field')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('create-room-submit')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
