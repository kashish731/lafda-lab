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
import 'package:party_games_app/domain/models/prompts.dart';
import 'package:party_games_app/features/gameplay/whos_that/whos_that_screen.dart';

class _StubWhosThatRepo extends GameDeckRepository {
  @override
  Future<List<WhosThatPrompt>> loadWhosThatPrompts() async => const [
    WhosThatPrompt(
      id: 's1',
      mood: PartyMood.cheeky,
      text: 'Forget why they walked into a room three times in one evening?',
    ),
    WhosThatPrompt(
      id: 's2',
      mood: PartyMood.cheeky,
      text: 'Turn a two-minute voice note into a full podcast episode?',
    ),
    WhosThatPrompt(
      id: 's3',
      mood: PartyMood.cheeky,
      text: 'Say "on my way" while still picking out an outfit?',
    ),
  ];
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

Widget _buildApp({
  required PartySessionController session,
  required AppFeedbackController feedback,
  int totalRounds = 2,
}) {
  return AppFeedbackScope(
    controller: feedback,
    child: PartySessionScope(
      controller: session,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: WhosThatScreen(
          repository: _StubWhosThatRepo(),
          random: Random(3),
          totalRounds: totalRounds,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'handoffs seal previous picks, reset candidate selection, enforce privacy, '
    'and switch final choice before locking',
    (tester) async {
      tester.view.physicalSize = const Size(412 * 2, 860 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final session = PartySessionController();
      for (var i = 0; i < 4; i++) {
        session.addPlayer(['Riya', 'Kabir', 'Maya', 'Dev'][i], avatarIndex: i);
      }
      session.selectMood(PartyMood.cheeky);
      final feedback = AppFeedbackController(enablePlatformAudio: false);
      addTearDown(() {
        session.dispose();
        feedback.dispose();
      });

      await tester.pumpWidget(
        _buildApp(session: session, feedback: feedback, totalRounds: 1),
      );
      await tester.pumpAndSettle();

      // Cast rail shows panel header and live broadcast stamp.
      expect(find.text('ON AIR'), findsOneWidget);
      expect(find.text("TONIGHT'S PANEL · 4 ON STAGE"), findsOneWidget);

      await tester.tap(find.byKey(const Key('start-voting-button')));
      await tester.pumpAndSettle();

      // Before first ballot, no sealed confirmation banner is displayed.
      expect(find.byKey(const Key('ballot-sealed-confirmation')), findsNothing);

      final voters = ['Riya', 'Kabir', 'Maya', 'Dev'];
      // 2-way tie: Riya picks Dev then switches to Kabir; Kabir picks Kabir;
      // Maya picks Maya (self-vote); Dev picks Maya.
      const finalPicks = ['player-2', 'player-2', 'player-3', 'player-3'];
      for (var i = 0; i < voters.length; i++) {
        expect(find.text('$i OF 4 VOTES LOCKED'), findsOneWidget);
        expect(find.text('Pass the phone to ${voters[i]}'), findsOneWidget);
        if (i > 0) {
          expect(
            find.text('Ballot #$i sealed & hidden from view'),
            findsOneWidget,
          );
        }
        // Strict privacy: no partial vote counts or verdict header before done.
        expect(find.text('1 vote'), findsNothing);
        expect(find.text('2 votes'), findsNothing);
        expect(find.text('THE GROUP HAS SPOKEN...'), findsNothing);

        await tester.tap(find.text("I'm ${voters[i]} — tap to reveal"));
        await tester.pumpAndSettle();

        // Previous voter's selection must be completely cleared.
        expect(find.text('PICKED'), findsNothing);
        expect(find.text('YOU'), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('lock-vote-button')))
              .onPressed,
          isNull,
        );

        if (i == 0) {
          // Arm Dev first, then change mind to Kabir before locking.
          await tester.tap(find.byKey(const Key('vote-option-player-4')));
          await tester.pumpAndSettle();
          expect(find.text('PICKED'), findsOneWidget);
        }

        await tester.tap(find.byKey(Key('vote-option-${finalPicks[i]}')));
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

      // Sealed envelope stage.
      expect(find.text('4 OF 4 VOTES LOCKED'), findsOneWidget);
      expect(find.text('All votes are locked in'), findsOneWidget);
      await tester.tap(find.byKey(const Key('reveal-votes-button')));
      await tester.pumpAndSettle();

      // 2-way split-jury tie showdown with VS medallion (Dev has 0 votes).
      expect(find.text('SPLIT JURY'), findsOneWidget);
      expect(find.text('VS'), findsOneWidget);
      expect(find.text('Deadlock · 2 votes each'), findsOneWidget);
      expect(find.textContaining("IT'S A TIE:"), findsOneWidget);
      expect(find.text('0 votes'), findsNWidgets(2));
    },
  );

  testWidgets('8-player compact 360x640 flow runs through defence verdict, reaction lock, '
      'and awards finale with zero overflow', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final session = PartySessionController();
    const names = [
      'Alexandria',
      'Bartholomew',
      'Kabir',
      'Evangeline',
      'Zoya',
      'Rohan',
      'Meera',
      'Vikram',
    ];
    for (var i = 0; i < names.length; i++) {
      session.addPlayer(names[i], avatarIndex: i);
    }
    session.selectMood(PartyMood.chaotic);
    final feedback = AppFeedbackController(enablePlatformAudio: false);
    addTearDown(() {
      session.dispose();
      feedback.dispose();
    });

    await tester.pumpWidget(
      _buildApp(session: session, feedback: feedback, totalRounds: 1),
    );
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.byKey(const Key('wt-pulse-debate')), 180);
    await tester.tap(find.byKey(const Key('wt-pulse-debate')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('start-voting-button')));
    await tester.pumpAndSettle();

    for (final name in names) {
      final btn = find.text("I'm $name — tap to reveal");
      await _scrollTo(tester, btn, 200);
      await tester.tap(btn);
      await tester.pumpAndSettle();

      final target = find.byKey(const Key('vote-option-player-3'));
      await _scrollTo(tester, target, 200);
      await tester.tap(target);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('lock-vote-button')));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const Key('reveal-votes-button')));
    await tester.pumpAndSettle();
    expect(find.text("IT'S KABIR!"), findsOneWidget);
    expect(find.text('UNANIMOUS'), findsOneWidget);
    expect(find.text('8 of 8 votes · 100%'), findsOneWidget);

    await _scrollTo(
      tester,
      find.byKey(const Key('defend-yourself-button')),
      220,
    );
    await tester.tap(find.byKey(const Key('defend-yourself-button')));
    await tester.pumpAndSettle();
    expect(find.text('HOT SEAT'), findsOneWidget);

    await _scrollTo(
      tester,
      find.byKey(const Key('defense-verdict-guilty')),
      200,
    );
    await tester.tap(find.byKey(const Key('defense-verdict-guilty')));
    await tester.pumpAndSettle();
    expect(find.text('JURY VERDICT: GUILTY'), findsOneWidget);

    await _scrollTo(tester, find.byKey(const Key('wt-reaction-iconic')), 200);
    await tester.tap(find.byKey(const Key('wt-reaction-iconic')));
    await tester.pumpAndSettle();
    expect(find.text('GROUP REACTION LOCKED'), findsOneWidget);

    await tester.tap(find.text('Back to vote totals'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('selected-reaction-badge')), findsOneWidget);
    expect(find.byKey(const Key('selected-verdict-badge')), findsOneWidget);

    await tester.tap(find.byKey(const Key('next-round-whos-that-button')));
    await tester.pumpAndSettle();
    expect(find.text("THAT'S A WRAP"), findsOneWidget);
    expect(find.text('FINAL STANDINGS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
