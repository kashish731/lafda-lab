import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/app/party_session_scope.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/data/local/game_deck_repository.dart';
import 'package:party_games_app/domain/games/bottle_spin_math.dart';
import 'package:party_games_app/domain/models/dare_category.dart';
import 'package:party_games_app/features/gameplay/dare_roulette/dare_roulette_screen.dart';

void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

void useSmallAndroidPhoneSize(WidgetTester tester) {
  // Compact 360x640 Android viewport.
  tester.view.physicalSize = const Size(720, 1280);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

Future<void> scrollCurrentList(
  WidgetTester tester,
  Finder finder,
  double delta,
) async {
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

Future<void> launchPartyToLobbyWithThreePlayers(WidgetTester tester) async {
  await tester.pumpWidget(const PartyGamesApp(enablePlatformAudio: false));
  await tester.pumpAndSettle();

  await tester.tap(find.text('START A PARTY'));
  await tester.pumpAndSettle();

  for (final name in ['Sam', 'Priya', 'Jo']) {
    await tester.enterText(find.byKey(const Key('nickname-field')), name);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Add'));
    await tester.pumpAndSettle();
  }

  await tester.tap(find.widgetWithText(FilledButton, 'Continue to lobby'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("Who's That? completes a full pass-the-phone round offline", (
    tester,
  ) async {
    usePhoneSize(tester);
    await launchPartyToLobbyWithThreePlayers(tester);

    await tester.tap(find.text('Next: How to play'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start Round 1'));
    await tester.pumpAndSettle();

    expect(find.text('Round 1 of 5'), findsOneWidget);

    await tester.tap(find.text('Skip prompt'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start secret voting'));
    await tester.pumpAndSettle();

    for (final voter in ['Sam', 'Priya', 'Jo']) {
      expect(find.text('Pass the phone to $voter'), findsOneWidget);
      await tester.tap(find.text("I'm $voter — tap to reveal"));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('vote-option-player-2')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lock in secret vote'));
      await tester.pumpAndSettle();
    }

    expect(find.text('All votes are locked in'), findsOneWidget);
    await tester.tap(find.text('Reveal votes'));
    await tester.pumpAndSettle();

    expect(find.text("IT'S PRIYA!"), findsOneWidget);
    expect(find.text('3 votes'), findsOneWidget);

    await tester.tap(find.text('Next round'));
    await tester.pumpAndSettle();
    expect(find.text('Round 2 of 5'), findsOneWidget);
  });

  testWidgets(
    'Dare Roulette Spin-the-Bottle locks button mid-spin, aligns visual angle '
    'with chosen player, shows 3 mystery cards, and completes reroll/skip/accept/reaction',
    (tester) async {
      usePhoneSize(tester);

      final sessionController = PartySessionController();
      for (final name in ['Riya', 'Kabir', 'Maya', 'Dev']) {
        sessionController.addPlayer(name);
      }
      sessionController.selectDareCategory(DareCategory.funny);
      final feedback = AppFeedbackController(enablePlatformAudio: false);
      addTearDown(() {
        sessionController.dispose();
        feedback.dispose();
      });

      final repo = GameDeckRepository();
      await tester.runAsync(repo.loadDarePrompts);

      await tester.pumpWidget(
        AppFeedbackScope(
          controller: feedback,
          child: PartySessionScope(
            controller: sessionController,
            child: MaterialApp(
              theme: AppTheme.dark(),
              home: DareRouletteScreen(
                repository: repo,
                random: Random(7),
                spinDuration: const Duration(milliseconds: 300),
                cardFlipDuration: const Duration(milliseconds: 120),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Circular spinner renders all 4 players.
      expect(find.byKey(const Key('bottle-spinner-arena')), findsOneWidget);
      for (final name in ['Riya', 'Kabir', 'Maya', 'Dev']) {
        expect(find.text(name), findsOneWidget);
      }

      // Trigger SPIN and verify button is disabled mid-spin.
      final spinButtonFinder = find.byKey(const Key('spin-bottle-button'));
      await tester.tap(spinButtonFinder);
      await tester.pump(const Duration(milliseconds: 100));

      final midSpinButton = tester.widget<FilledButton>(spinButtonFinder);
      expect(midSpinButton.onPressed, isNull);
      expect(find.text('SPINNING...'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('THE BOTTLE HAS CHOSEN...'), findsOneWidget);

      // Verify the visual bottle's Transform rotation points at the revealed player.
      final bottleTransform = tester.widget<Transform>(
        find.byKey(const Key('bottle-transform')),
      );
      final matrix = bottleTransform.transform;
      final visualAngle = atan2(matrix.entry(1, 0), matrix.entry(0, 0));
      final pointedIndex = BottleSpinMath.pointedPlayerIndex(visualAngle, 4);
      final expectedPlayerName =
          sessionController.roster.players[pointedIndex].nickname;
      expect(find.text('${expectedPlayerName.toUpperCase()}!'), findsOneWidget);

      // Advance to Mystery Cards ("PICK YOUR FATE.").
      await tester.tap(find.byKey(const Key('pick-fate-button')));
      await tester.pumpAndSettle();
      expect(find.text('PICK YOUR FATE.'), findsOneWidget);
      expect(find.byKey(const Key('mystery-card-0')), findsOneWidget);
      expect(find.byKey(const Key('mystery-card-1')), findsOneWidget);
      expect(find.byKey(const Key('mystery-card-2')), findsOneWidget);

      // Tap card 1 -> flips -> reveals dare ("YOUR FATE HAS BEEN SEALED.").
      await tester.tap(find.byKey(const Key('mystery-card-1')));
      await tester.pump(const Duration(milliseconds: 40));
      // Other cards are dimmed/unavailable mid-flip.
      expect(find.text('Revealing your fate...'), findsOneWidget);
      await tester.pumpAndSettle();

      expect(find.text('YOUR FATE HAS BEEN SEALED.'), findsOneWidget);
      expect(find.text("$expectedPlayerName's challenge"), findsOneWidget);

      // Reroll once -> keeps same player -> disables reroll.
      final firstDareText = tester
          .widget<Text>(find.byKey(const Key('revealed-dare-text')))
          .data;
      await tester.tap(find.byKey(const Key('reroll-dare-button')));
      await tester.pumpAndSettle();
      expect(find.text("$expectedPlayerName's challenge"), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('revealed-dare-text'))).data,
        isNot(firstDareText),
      );
      expect(
        tester
            .widget<OutlinedButton>(find.byKey(const Key('reroll-dare-button')))
            .onPressed,
        isNull,
      );

      // Skip with confirmation dialog does not end the game.
      await tester.tap(find.byKey(const Key('skip-dare-button')));
      await tester.pumpAndSettle();
      expect(find.text('Skip this dare?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-skip-button')));
      await tester.pumpAndSettle();
      expect(find.text('Skipped with zero drama'), findsOneWidget);

      await tester.tap(find.byKey(const Key('next-round-button')));
      await tester.pumpAndSettle();
      expect(find.text('Round 2'), findsOneWidget);
      expect(find.text('SPIN'), findsOneWidget);

      // Round 2: spin -> mystery card -> accept -> complete -> group reaction -> next round.
      await tester.tap(spinButtonFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pick-fate-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('mystery-card-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('accept-dare-button')));
      await tester.pumpAndSettle();
      expect(find.text('STAGE IS YOURS'), findsOneWidget);

      await tester.tap(find.byKey(const Key('complete-dare-button')));
      await tester.pumpAndSettle();
      expect(find.text('CROWD VERDICT'), findsOneWidget);

      await tester.tap(find.byKey(const Key('reaction-iconic')));
      await tester.pumpAndSettle();
      expect(find.text('RATED ICONIC'), findsOneWidget);
      expect(find.textContaining('Respect,'), findsOneWidget);
    },
  );

  testWidgets(
    'Dare Roulette arena & mystery cards render cleanly with 8 long names on '
    'a small 360x640 Android phone without overflow',
    (tester) async {
      useSmallAndroidPhoneSize(tester);

      final sessionController = PartySessionController();
      for (final name in [
        'Alexandria',
        'Bartholomew',
        'Christopher',
        'Evangeline',
        'Maximilian',
        'Gwendolyn',
        'Sebastian',
        'Valentina',
      ]) {
        sessionController.addPlayer(name);
      }
      final feedback = AppFeedbackController(enablePlatformAudio: false);
      addTearDown(() {
        sessionController.dispose();
        feedback.dispose();
      });

      final repo = GameDeckRepository();
      await tester.runAsync(repo.loadDarePrompts);

      await tester.pumpWidget(
        AppFeedbackScope(
          controller: feedback,
          child: PartySessionScope(
            controller: sessionController,
            child: MaterialApp(
              theme: AppTheme.dark(),
              home: DareRouletteScreen(
                repository: repo,
                random: Random(3),
                spinDuration: const Duration(milliseconds: 100),
                cardFlipDuration: const Duration(milliseconds: 60),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bottle-spinner-arena')), findsOneWidget);
      await tester.tap(find.byKey(const Key('spin-bottle-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('pick-fate-button')));
      await tester.pumpAndSettle();
      expect(find.text('PICK YOUR FATE.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('mystery-card-2')));
      await tester.pumpAndSettle();
      expect(find.text('YOUR FATE HAS BEEN SEALED.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('accept-dare-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('complete-dare-button')));
      await tester.pumpAndSettle();
      expect(find.text('CROWD VERDICT'), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'The Impostor deals secret roles, runs clues, and resolves votes',
    (tester) async {
      usePhoneSize(tester);
      await launchPartyToLobbyWithThreePlayers(tester);

      final impostorCard = find.byKey(const Key('lobby-game-impostor'));
      await scrollCurrentList(tester, impostorCard, 200);
      await tester.tap(impostorCard);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Next: How to play'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start Round 1'));
      await tester.pumpAndSettle();

      for (var i = 0; i < 3; i++) {
        final name = ['Sam', 'Priya', 'Jo'][i];
        expect(find.text('Pass the phone to $name'), findsOneWidget);
        await tester.tap(find.text("I'm $name — tap to reveal"));
        await tester.pumpAndSettle();

        final hideLabel = i < 2 ? 'Hide & pass phone' : 'Hide & start clues';
        await tester.tap(find.text(hideLabel));
        await tester.pumpAndSettle();
      }

      expect(find.text('CLUE & DISCUSSION'), findsOneWidget);
      expect(find.textContaining('2 quick rounds'), findsOneWidget);

      await tester.tap(find.text('Ready to vote'));
      await tester.pumpAndSettle();

      final voters = ['Sam', 'Priya', 'Jo'];
      final targets = ['player-2', 'player-3', 'player-1'];
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text("I'm ${voters[i]} — tap to reveal"));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(Key('suspect-option-${targets[i]}')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lock in suspect'));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Reveal the verdict'));
      await tester.pumpAndSettle();

      expect(find.text('THE GROUP HAS MADE ITS DECISION.'), findsOneWidget);
      await tester.tap(find.text('Unmask The Impostor'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Split vote'), findsOneWidget);
      expect(find.text('Play another round'), findsOneWidget);
    },
  );
}
