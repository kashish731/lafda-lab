import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/app/party_session_scope.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/data/local/game_deck_repository.dart';
import 'package:party_games_app/domain/models/party_mood.dart';
import 'package:party_games_app/features/gameplay/whos_that/whos_that_screen.dart';

void _useSmallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(720, 1280);
  tester.view.devicePixelRatio = 2.0;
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
  testWidgets(
    "Who's That? Batch 2: progress, privacy concealment, defence timer, "
    'reactions, tie handling, and final summary on 360x640 screen',
    (tester) async {
      _useSmallPhone(tester);

      final session = PartySessionController();
      session.addPlayer('Alex');
      session.addPlayer('Riya');
      session.addPlayer('Sam');
      session.selectMood(PartyMood.cheeky);
      final feedback = AppFeedbackController(enablePlatformAudio: false);
      addTearDown(() {
        session.dispose();
        feedback.dispose();
      });

      final repo = GameDeckRepository();
      await tester.runAsync(repo.loadWhosThatPrompts);

      await tester.pumpWidget(
        AppFeedbackScope(
          controller: feedback,
          child: PartySessionScope(
            controller: session,
            child: MaterialApp(
              theme: AppTheme.dark(),
              home: WhosThatScreen(
                repository: repo,
                random: Random(4),
                totalRounds: 2,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Question presentation & category badge + skip prompt.
      expect(find.text("WHO'S MOST LIKELY TO..."), findsOneWidget);
      expect(find.byKey(const Key('question-category-cheeky')), findsOneWidget);
      final initialQuestion = tester
          .widget<Text>(find.byKey(const Key('whos-that-question-text')))
          .data;

      await _scrollTo(tester, find.byKey(const Key('skip-prompt-button')), 200);
      await tester.tap(find.byKey(const Key('skip-prompt-button')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('whos-that-question-text')))
            .data,
        isNot(initialQuestion),
      );
      await _scrollTo(tester, find.text('Round 1 of 2'), -200);
      expect(find.text('Round 1 of 2'), findsOneWidget);

      // 2. Private voting with anonymous progress & privacy assertions.
      await tester.tap(find.byKey(const Key('start-voting-button')));
      await tester.pumpAndSettle();

      final voters = ['Alex', 'Riya', 'Sam'];
      for (var i = 0; i < voters.length; i++) {
        expect(find.text('$i OF 3 VOTES LOCKED'), findsOneWidget);
        // Privacy: partial vote counts and reveal text never appear during voting.
        expect(find.text('1 vote'), findsNothing);
        expect(find.text('2 votes'), findsNothing);
        expect(find.text('THE GROUP HAS SPOKEN...'), findsNothing);

        final revealBtn = find.text("I'm ${voters[i]} — tap to reveal");
        await _scrollTo(tester, revealBtn, 200);
        await tester.tap(revealBtn);
        await tester.pumpAndSettle();

        // Lock button disabled until a candidate is picked.
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('lock-vote-button')))
              .onPressed,
          isNull,
        );

        await _scrollTo(
          tester,
          find.byKey(const Key('vote-option-player-1')),
          200,
        );
        await tester.tap(find.byKey(const Key('vote-option-player-1')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('lock-vote-button')));
        await tester.pumpAndSettle();
      }

      expect(find.text('3 OF 3 VOTES LOCKED'), findsOneWidget);
      expect(find.text('THE GROUP HAS SPOKEN...'), findsOneWidget);

      // 3. Dramatic reveal (unanimous for Alex).
      await tester.tap(find.byKey(const Key('reveal-votes-button')));
      await tester.pumpAndSettle();

      expect(find.text("IT'S ALEX!"), findsOneWidget);
      expect(find.text('UNANIMOUS'), findsOneWidget);
      expect(find.text('3 votes'), findsOneWidget);

      // 4. Optional Defend Yourself + 15s timer + group reaction.
      await _scrollTo(
        tester,
        find.byKey(const Key('defend-yourself-button')),
        200,
      );
      await tester.tap(find.byKey(const Key('defend-yourself-button')));
      await tester.pumpAndSettle();

      expect(find.text('DEFEND YOURSELF'), findsOneWidget);
      await _scrollTo(
        tester,
        find.byKey(const Key('defense-timer-toggle')),
        200,
      );
      expect(find.text('0:15'), findsOneWidget);
      await tester.tap(find.byKey(const Key('defense-timer-toggle')));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('0:13'), findsOneWidget);
      await tester.tap(find.byKey(const Key('defense-timer-reset')));
      await tester.pump();
      expect(find.text('0:15'), findsOneWidget);

      await _scrollTo(tester, find.byKey(const Key('wt-reaction-soTrue')), 200);
      await tester.tap(find.byKey(const Key('wt-reaction-soTrue')));
      await tester.pumpAndSettle();
      expect(find.text('GROUP REACTION LOCKED'), findsOneWidget);

      // 5. Round 2: 3-way tie.
      await tester.tap(
        find.byKey(const Key('next-round-after-defense-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Round 2 of 2'), findsOneWidget);

      await tester.tap(find.byKey(const Key('start-voting-button')));
      await tester.pumpAndSettle();

      const tieTargets = ['player-1', 'player-2', 'player-3'];
      for (var i = 0; i < 3; i++) {
        final revealBtn = find.text("I'm ${voters[i]} — tap to reveal");
        await _scrollTo(tester, revealBtn, 200);
        await tester.tap(revealBtn);
        await tester.pumpAndSettle();
        await _scrollTo(
          tester,
          find.byKey(Key('vote-option-${tieTargets[i]}')),
          200,
        );
        await tester.tap(find.byKey(Key('vote-option-${tieTargets[i]}')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('lock-vote-button')));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(const Key('reveal-votes-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining("IT'S A TIE:"), findsOneWidget);

      // 6. Final summary with real awards and zero overflow on 360x640.
      await tester.tap(find.byKey(const Key('next-round-whos-that-button')));
      await tester.pumpAndSettle();

      expect(find.text("THAT'S A WRAP"), findsOneWidget);
      expect(find.text('2 rounds · 6 secret votes'), findsOneWidget);
      expect(find.text('Night awards'), findsOneWidget);
      expect(find.text('MAIN CHARACTER'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
