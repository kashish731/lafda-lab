import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/app/party_session_scope.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/data/local/game_deck_repository.dart';
import 'package:party_games_app/features/gameplay/impostor/impostor_screen.dart';

void _useSmallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _scrollTo(WidgetTester tester, Finder finder, double delta) async {
  await tester.scrollUntilVisible(
    finder,
    delta,
    scrollable: find
        .descendant(
          of: find.byType(ListView).last,
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'all 24 Impostor word packs are valid, unique, and have 5 unique decoys',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final repo = GameDeckRepository();
      final packs = await repo.loadImpostorPacks();

      expect(packs.length, 24);
      expect(packs.map((p) => p.id).toSet().length, 24);
      expect(
        packs.map((p) => p.secretWord.toLowerCase()).toSet().length,
        24,
        reason: 'All 24 secret words must be unique',
      );

      for (final pack in packs) {
        expect(pack.category.trim(), isNotEmpty, reason: pack.id);
        expect(pack.hint.trim(), isNotEmpty, reason: pack.id);
        expect(pack.secretWord.trim(), isNotEmpty, reason: pack.id);
        expect(pack.decoys.length, 5, reason: '${pack.id} must have 5 decoys');
        expect(
          pack.decoys.map((d) => d.toLowerCase()).toSet().length,
          5,
          reason: '${pack.id} decoys must be unique',
        );
        expect(
          pack.decoys.map((d) => d.toLowerCase()),
          isNot(contains(pack.secretWord.toLowerCase())),
          reason: '${pack.id} secretWord must not appear in decoys',
        );
      }
    },
  );

  testWidgets('The Impostor Batch 3: private role reveal, clue turns, discussion timer, '
      'private voting, 2-beat accusation reveal, 6-word final guess, and recap '
      'on 360x640 screen without overflow', (tester) async {
    _useSmallPhone(tester);

    final sessionController = PartySessionController();
    for (final name in ['Alex', 'Riya', 'Sam']) {
      sessionController.addPlayer(name);
    }
    final feedback = AppFeedbackController(enablePlatformAudio: false);
    addTearDown(() {
      sessionController.dispose();
      feedback.dispose();
    });

    final repo = GameDeckRepository();
    await tester.runAsync(repo.loadImpostorPacks);

    await tester.pumpWidget(
      AppFeedbackScope(
        controller: feedback,
        child: PartySessionScope(
          controller: sessionController,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: ImpostorScreen(repository: repo, random: Random(10)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Secret role deal: exactly 1 impostor (sees hint, never secret word)
    // and 2 crewmates (see secret word, never impostor label).
    const players = ['Alex', 'Riya', 'Sam'];
    String? impostorName;
    String? impostorId;
    String? secretWord;

    for (var i = 0; i < players.length; i++) {
      final name = players[i];
      expect(find.text('Pass the phone to $name'), findsOneWidget);
      // Privacy: handoff screen conceals previous role/word.
      expect(find.byKey(const Key('secret-word-text')), findsNothing);
      expect(find.byKey(const Key('impostor-hint-text')), findsNothing);

      final revealBtn = find.text("I'm $name — tap to reveal");
      await _scrollTo(tester, revealBtn, 200);
      await tester.tap(revealBtn);
      await tester.pumpAndSettle();

      if (find.text("YOU'RE THE IMPOSTOR.").evaluate().isNotEmpty) {
        impostorName = name;
        impostorId = 'player-${i + 1}';
        expect(find.byKey(const Key('impostor-hint-text')), findsOneWidget);
        expect(find.byKey(const Key('secret-word-text')), findsNothing);
      } else {
        expect(find.text("YOU'RE IN THE CLEAR."), findsOneWidget);
        final wordWidget = tester.widget<Text>(
          find.byKey(const Key('secret-word-text')),
        );
        secretWord = wordWidget.data!.replaceFirst('⚡ ', '');
        expect(find.byKey(const Key('impostor-hint-text')), findsNothing);
      }

      await tester.tap(find.byKey(const Key('hide-role-button')));
      await tester.pumpAndSettle();
    }

    expect(impostorName, isNotNull);
    expect(impostorId, isNotNull);
    expect(secretWord, isNotNull);

    // 2. Clue round (2 quick laps = 6 turns for 3 players) + clue history.
    expect(find.text('CLUE & DISCUSSION'), findsOneWidget);
    expect(find.text('Lap 1 of 2 · 0/6'), findsOneWidget);
    // Privacy: secret word never appears during clue round.
    expect(find.textContaining(secretWord!), findsNothing);

    for (var turn = 0; turn < 6; turn++) {
      if (turn == 0) {
        await _scrollTo(tester, find.byKey(const Key('clue-note-input')), 200);
        await tester.enterText(
          find.byKey(const Key('clue-note-input')),
          'Crispy vibe',
        );
      }
      await _scrollTo(tester, find.byKey(const Key('clue-given-button')), 200);
      await tester.tap(find.byKey(const Key('clue-given-button')));
      await tester.pumpAndSettle();
    }

    // 3. Dedicated discussion phase with timer, interrogation, & clue history.
    expect(find.text('THE CLUES ARE IN.'), findsOneWidget);
    expect(find.text('0:45'), findsOneWidget);
    await _scrollTo(
      tester,
      find.byKey(const Key('discussion-timer-toggle')),
      200,
    );
    await tester.tap(find.byKey(const Key('discussion-timer-toggle')));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('0:43'), findsOneWidget);
    await tester.tap(find.byKey(const Key('discussion-timer-reset')));
    await tester.pump();
    expect(find.text('0:45'), findsOneWidget);

    await _scrollTo(tester, find.byKey(const Key('interrogate-player-1')), 200);
    await tester.tap(find.byKey(const Key('interrogate-player-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('interrogation-prompt-box')), findsOneWidget);

    await _scrollTo(tester, find.byKey(const Key('clue-history-card')), 200);
    expect(find.text('Crispy vibe'), findsOneWidget);

    // 4. Private suspect voting (no self-voting, anonymous progress).
    await tester.tap(find.byKey(const Key('ready-to-vote-button')));
    await tester.pumpAndSettle();

    for (var i = 0; i < players.length; i++) {
      final voterId = 'player-${i + 1}';
      expect(find.text('$i OF 3 VOTES LOCKED'), findsOneWidget);
      expect(find.text('THE GROUP HAS MADE ITS DECISION.'), findsNothing);

      final revealBtn = find.text("I'm ${players[i]} — tap to reveal");
      await _scrollTo(tester, revealBtn, 200);
      await tester.tap(revealBtn);
      await tester.pumpAndSettle();

      // Self-vote option must NOT be rendered.
      expect(find.byKey(Key('suspect-option-$voterId')), findsNothing);
      // Lock button disabled until a suspect is tapped.
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('lock-suspect-button')))
            .onPressed,
        isNull,
      );

      final targetId = voterId == impostorId
          ? (voterId == 'player-1' ? 'player-2' : 'player-1')
          : impostorId!;
      await _scrollTo(tester, find.byKey(Key('suspect-option-$targetId')), 200);
      await tester.tap(find.byKey(Key('suspect-option-$targetId')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('lock-suspect-button')));
      await tester.pumpAndSettle();
    }

    expect(find.text('3 OF 3 VOTES LOCKED'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reveal-verdict-button')));
    await tester.pumpAndSettle();

    // 5. Dramatic accusation reveal (conceals secret word until recap).
    expect(find.text('THE GROUP HAS MADE ITS DECISION.'), findsOneWidget);
    expect(
      find.text('MOST SUSPECTED: ${impostorName!.toUpperCase()}!'),
      findsOneWidget,
    );
    expect(find.textContaining(secretWord), findsNothing);

    // 6. Unmask -> CAUGHT IN 4K + 6-word final guess.
    await tester.tap(find.byKey(const Key('unmask-impostor-button')));
    await tester.pumpAndSettle();

    expect(find.text('CAUGHT IN 4K.'), findsOneWidget);
    expect(
      find.text('${impostorName.toUpperCase()} WAS THE IMPOSTOR.'),
      findsOneWidget,
    );

    final guessFinder = find.byKey(Key('word-guess-$secretWord'));
    await _scrollTo(tester, guessFinder, 200);
    await tester.tap(guessFinder);
    await tester.pumpAndSettle();

    // 7. Recap shows impostor steal, secret word, and real Smoothest Bluff award.
    expect(find.text('$impostorName stole the win!'), findsOneWidget);
    expect(find.text('⚡ $secretWord'), findsOneWidget);
    expect(find.text('SMOOTHEST BLUFF'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
