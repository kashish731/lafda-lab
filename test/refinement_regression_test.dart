import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/app/party_session_scope.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/data/local/game_deck_repository.dart';
import 'package:party_games_app/domain/games/bottle_spin_math.dart';
import 'package:party_games_app/domain/games/whos_that_engine.dart';
import 'package:party_games_app/domain/models/dare_category.dart';
import 'package:party_games_app/domain/models/party_mood.dart';
import 'package:party_games_app/domain/models/player.dart';
import 'package:party_games_app/domain/models/prompts.dart';
import 'package:party_games_app/features/gameplay/dare_roulette/dare_roulette_screen.dart';
import 'package:party_games_app/features/gameplay/dare_roulette/widgets/bottle_painter.dart';
import 'package:party_games_app/features/gameplay/impostor/impostor_screen.dart';
import 'package:party_games_app/features/gameplay/whos_that/whos_that_screen.dart';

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
    'PartyBottlePainter paints spinning and landed glass states cleanly',
    () {
      for (final state in [(false, false), (true, false), (false, true)]) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        PartyBottlePainter(
          isSpinning: state.$1,
          isLanded: state.$2,
        ).paint(canvas, const Size(72, 148));
        final picture = recorder.endRecording();
        expect(picture, isNotNull);
      }
    },
  );

  test('WhosThatEngine enforces phase guard for submitDefenseVerdict', () {
    final players = [
      const Player(id: 'p1', nickname: 'Alex', avatarIndex: 0),
      const Player(id: 'p2', nickname: 'Riya', avatarIndex: 1),
      const Player(id: 'p3', nickname: 'Sam', avatarIndex: 2),
    ];
    final prompts = [
      const WhosThatPrompt(
        id: 'q1',
        mood: PartyMood.cheeky,
        text: 'Prompt one?',
      ),
      const WhosThatPrompt(
        id: 'q2',
        mood: PartyMood.cheeky,
        text: 'Prompt two?',
      ),
    ];

    final engine = WhosThatEngine(
      players: players,
      prompts: prompts,
      mood: PartyMood.cheeky,
      totalRounds: 2,
      random: Random(1),
    );

    expect(
      () => engine.submitDefenseVerdict(WhosThatDefenseVerdict.forgiven),
      throwsStateError,
    );

    engine.beginVoting();
    for (var i = 0; i < players.length; i++) {
      engine.revealBallot();
      engine.submitVote('p2');
    }
    engine.revealResults();
    engine.startDefense();
    engine.submitDefenseVerdict(WhosThatDefenseVerdict.ownedIt);

    expect(
      engine.latestRoundResult?.defenseVerdict,
      WhosThatDefenseVerdict.ownedIt,
    );
  });

  testWidgets(
    'Dare Roulette 8-player full spin-to-reaction flow aligns bottle on 360x640',
    (tester) async {
      _useSmallPhone(tester);

      final session = PartySessionController();
      for (var i = 1; i <= 8; i++) {
        session.addPlayer('Player$i');
      }
      session.selectDareCategory(DareCategory.chaotic);
      final feedback = AppFeedbackController(enablePlatformAudio: false);
      addTearDown(() {
        session.dispose();
        feedback.dispose();
      });

      final repo = GameDeckRepository();
      await tester.runAsync(repo.loadDarePrompts);

      await tester.pumpWidget(
        AppFeedbackScope(
          controller: feedback,
          child: PartySessionScope(
            controller: session,
            child: MaterialApp(
              theme: AppTheme.dark(),
              home: DareRouletteScreen(
                repository: repo,
                random: Random(11),
                spinDuration: const Duration(milliseconds: 240),
                cardFlipDuration: const Duration(milliseconds: 100),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('spin-bottle-button')));
      await tester.pumpAndSettle();

      final bottleTransform = tester.widget<Transform>(
        find.byKey(const Key('bottle-transform')),
      );
      final matrix = bottleTransform.transform;
      final visualAngle = atan2(matrix.entry(1, 0), matrix.entry(0, 0));
      final pointedIndex = BottleSpinMath.pointedPlayerIndex(visualAngle, 8);
      final chosenName = session.roster.players[pointedIndex].nickname;
      expect(find.text('${chosenName.toUpperCase()}!'), findsOneWidget);

      await _scrollTo(tester, find.byKey(const Key('pick-fate-button')), 200);
      await tester.tap(find.byKey(const Key('pick-fate-button')));
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.byKey(const Key('mystery-card-0')), 200);
      await tester.tap(find.byKey(const Key('mystery-card-0')));
      await tester.pumpAndSettle();

      expect(find.text('YOUR FATE HAS BEEN SEALED.'), findsOneWidget);
      await _scrollTo(tester, find.byKey(const Key('accept-dare-button')), 200);
      await tester.tap(find.byKey(const Key('accept-dare-button')));
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const Key('complete-dare-button')),
        200,
      );
      await tester.tap(find.byKey(const Key('complete-dare-button')));
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.byKey(const Key('reaction-iconic')), 200);
      await tester.tap(find.byKey(const Key('reaction-iconic')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    "Who's That? 4-player social room pulse, defence time-up banner, and jury verdict",
    (tester) async {
      _useSmallPhone(tester);

      final session = PartySessionController();
      for (final name in ['Alex', 'Riya', 'Sam', 'Zoya']) {
        session.addPlayer(name);
      }
      session.selectMood(PartyMood.chill);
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
                random: Random(2),
                totalRounds: 1,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.byKey(const Key('wt-pulse-instant')), 200);
      await tester.tap(find.byKey(const Key('wt-pulse-instant')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('start-voting-button')));
      await tester.pumpAndSettle();

      for (final voter in ['Alex', 'Riya', 'Sam', 'Zoya']) {
        final revealBtn = find.text("I'm $voter — tap to reveal");
        await _scrollTo(tester, revealBtn, 200);
        await tester.tap(revealBtn);
        await tester.pumpAndSettle();

        await _scrollTo(
          tester,
          find.byKey(const Key('vote-option-player-2')),
          200,
        );
        await tester.tap(find.byKey(const Key('vote-option-player-2')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Choice armed — lock it in below before passing the phone.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('lock-vote-button')));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(const Key('reveal-votes-button')));
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const Key('defend-yourself-button')),
        200,
      );
      await tester.tap(find.byKey(const Key('defend-yourself-button')));
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const Key('defense-timer-toggle')),
        200,
      );
      await tester.tap(find.byKey(const Key('defense-timer-toggle')));
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('defense-times-up-banner')), findsOneWidget);

      await _scrollTo(
        tester,
        find.byKey(const Key('defense-verdict-ownedIt')),
        200,
      );
      await tester.tap(find.byKey(const Key('defense-verdict-ownedIt')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Back to vote totals'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('selected-verdict-badge')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'The Impostor 8-player clue lap, discussion timer-up, interrogation cycle & sus flag',
    (tester) async {
      _useSmallPhone(tester);

      final session = PartySessionController();
      for (var i = 1; i <= 8; i++) {
        session.addPlayer('P$i');
      }
      final feedback = AppFeedbackController(enablePlatformAudio: false);
      addTearDown(() {
        session.dispose();
        feedback.dispose();
      });

      final repo = GameDeckRepository();
      await tester.runAsync(repo.loadImpostorPacks);

      await tester.pumpWidget(
        AppFeedbackScope(
          controller: feedback,
          child: PartySessionScope(
            controller: session,
            child: MaterialApp(
              theme: AppTheme.dark(),
              home: ImpostorScreen(repository: repo, random: Random(5)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (var i = 1; i <= 8; i++) {
        final revealBtn = find.text("I'm P$i — tap to reveal");
        await _scrollTo(tester, revealBtn, 200);
        await tester.tap(revealBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('hide-role-button')));
        await tester.pumpAndSettle();
      }

      // 8 players -> 1 clue lap of 8 turns.
      expect(find.text('Lap 1 of 1 · 0/8'), findsOneWidget);
      expect(find.text('LIVE'), findsOneWidget);

      for (var t = 0; t < 8; t++) {
        await _scrollTo(
          tester,
          find.byKey(const Key('clue-given-button')),
          200,
        );
        await tester.tap(find.byKey(const Key('clue-given-button')));
        await tester.pumpAndSettle();
      }

      expect(find.text('THE CLUES ARE IN.'), findsOneWidget);

      await _scrollTo(
        tester,
        find.byKey(const Key('discussion-timer-toggle')),
        200,
      );
      await tester.tap(find.byKey(const Key('discussion-timer-toggle')));
      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('discussion-times-up-banner')),
        findsOneWidget,
      );

      await _scrollTo(
        tester,
        find.byKey(const Key('interrogate-player-1')),
        200,
      );
      await tester.tap(find.byKey(const Key('interrogate-player-1')));
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const Key('next-interrogation-question')),
        200,
      );
      await tester.tap(find.byKey(const Key('next-interrogation-question')));
      await tester.pumpAndSettle();

      await _scrollTo(
        tester,
        find.byKey(const Key('flag-suspect-player-1')),
        200,
      );
      await tester.tap(find.byKey(const Key('flag-suspect-player-1')));
      await tester.pumpAndSettle();
      expect(find.text('👀'), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );
}
