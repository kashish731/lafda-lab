import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/app/party_session_scope.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/data/local/game_deck_repository.dart';
import 'package:party_games_app/features/gameplay/impostor/impostor_screen.dart';
import 'package:party_games_app/features/gameplay/impostor/widgets/noir_dossier_widgets.dart';
import 'package:party_games_app/domain/models/player.dart';
import 'package:party_games_app/domain/models/prompts.dart';

Future<void> _pumpImpostor(
  WidgetTester tester, {
  required List<String> names,
  required int seed,
  Size size = const Size(412, 860),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final session = PartySessionController();
  for (final name in names) {
    session.addPlayer(name);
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
          home: ImpostorScreen(repository: repo, random: Random(seed)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    180,
    scrollable: find
        .descendant(
          of: find.byType(ListView).first,
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<({String impostorId, String impostorName, String secretWord})>
_dealAllRoles(WidgetTester tester, List<String> names) async {
  String? impostorId;
  String? impostorName;
  String? secretWord;

  for (var i = 0; i < names.length; i++) {
    final name = names[i];
    expect(find.text('Pass the phone to $name'), findsOneWidget);
    if (i == 0) {
      expect(find.byKey(const Key('role-sealed-confirmation')), findsNothing);
    } else {
      expect(find.text('Dossier #$i sealed & hidden'), findsOneWidget);
    }
    expect(find.byKey(const Key('secret-word-text')), findsNothing);
    expect(find.byKey(const Key('impostor-hint-text')), findsNothing);
    if (secretWord != null) {
      expect(find.textContaining(secretWord), findsNothing);
    }

    await _scrollTap(tester, find.text("I'm $name — tap to reveal"));
    if (find.text("YOU'RE THE IMPOSTOR.").evaluate().isNotEmpty) {
      impostorId = 'player-${i + 1}';
      impostorName = name;
      expect(find.byKey(const Key('impostor-hint-text')), findsOneWidget);
      expect(find.byKey(const Key('secret-word-text')), findsNothing);
      if (secretWord != null) {
        expect(find.textContaining(secretWord), findsNothing);
      }
    } else {
      expect(find.text("YOU'RE IN THE CLEAR."), findsOneWidget);
      final w = tester.widget<Text>(find.byKey(const Key('secret-word-text')));
      secretWord = w.data!.replaceFirst('⚡ ', '');
      expect(find.byKey(const Key('impostor-hint-text')), findsNothing);
    }

    await tester.tap(find.byKey(const Key('hide-role-button')));
    await tester.pumpAndSettle();
  }

  return (
    impostorId: impostorId!,
    impostorName: impostorName!,
    secretWord: secretWord!,
  );
}

void main() {
  test('noirCompetitionRanks assigns shared ranks for ties (1, 1, 3)', () {
    const p1 = Player(id: '1', nickname: 'A', avatarIndex: 0);
    const p2 = Player(id: '2', nickname: 'B', avatarIndex: 1);
    const p3 = Player(id: '3', nickname: 'C', avatarIndex: 2);
    expect(
      noirCompetitionRanks(const [
        PlayerVoteTally(player: p1, votes: 2),
        PlayerVoteTally(player: p2, votes: 2),
        PlayerVoteTally(player: p3, votes: 0),
      ]),
      [1, 1, 3],
    );
  });

  test('noirBalancedRows splits 3–8 suspects symmetrically', () {
    List<int> lengths(int count) =>
        noirBalancedRows(List.generate(count, (i) => i))
            .map((r) => r.length)
            .toList();
    expect(lengths(2), [2]);
    expect(lengths(3), [3]);
    expect(lengths(4), [2, 2]);
    expect(lengths(5), [3, 2]);
    expect(lengths(6), [3, 3]);
    expect(lengths(7), [3, 3, 1]);
  });

  testWidgets(
    'tie deadlock shows VS duel, competition ranks, and Best Poker Face + '
    'Most Suspicious Clue plaques while hiding secrets before unmask',
    (tester) async {
      const names = ['Alex', 'Riya', 'Sam', 'Kabir'];
      await _pumpImpostor(tester, names: names, seed: 10);

      final dealt = await _dealAllRoles(tester, names);
      expect(find.text('CASE #01'), findsOneWidget);
      expect(find.textContaining(dealt.secretWord), findsNothing);

      // Record a note for the active first speaker and verify interrogation recall.
      final firstSpeakerName = tester
          .widget<Text>(find.byKey(const Key('active-speaker-name')))
          .data!;
      final firstSpeakerIdx = names.indexOf(firstSpeakerName);
      final firstSpeakerId = 'player-${firstSpeakerIdx + 1}';

      await tester.enterText(
        find.byKey(const Key('clue-note-input')),
        'Late night chaos',
      );
      await _scrollTap(tester, find.byKey(const Key('clue-given-button')));
      expect(find.text('EV-01'), findsOneWidget);
      expect(find.text('Late night chaos'), findsOneWidget);

      await _scrollTap(
        tester,
        find.byKey(const Key('skip-to-discussion-button')),
      );
      expect(find.text('THE CLUES ARE IN.'), findsOneWidget);
      expect(find.textContaining(dealt.secretWord), findsNothing);

      await _scrollTap(tester, find.byKey(Key('interrogate-$firstSpeakerId')));
      expect(find.text('Logged clue: Late night chaos'), findsOneWidget);
      expect(find.text('Q1/4'), findsOneWidget);
      await _scrollTap(
        tester,
        find.byKey(const Key('next-interrogation-question')),
      );
      expect(find.text('Q2/4'), findsOneWidget);

      // Flagging a suspect updates the desk badge without crashing.
      await _scrollTap(tester, find.byKey(Key('flag-suspect-$firstSpeakerId')));
      expect(find.text('1 FLAGGED SUS'), findsOneWidget);
      expect(find.text('Flagged sus'), findsOneWidget);

      // Move into voting and force a 2–2 tie between the impostor and an innocent.
      await tester.tap(find.byKey(const Key('ready-to-vote-button')));
      await tester.pumpAndSettle();

      final innocentRivalId = dealt.impostorId == 'player-1'
          ? 'player-2'
          : 'player-1';
      final otherIds = [
        for (var i = 1; i <= 4; i++)
          if ('player-$i' != dealt.impostorId && 'player-$i' != innocentRivalId)
            'player-$i',
      ];
      final votePlan = <String, String>{
        dealt.impostorId: innocentRivalId,
        otherIds[0]: innocentRivalId,
        innocentRivalId: dealt.impostorId,
        otherIds[1]: dealt.impostorId,
      };

      for (var i = 0; i < names.length; i++) {
        final voterId = 'player-${i + 1}';
        if (i > 0) {
          expect(find.text('Ballot #$i sealed & hidden'), findsOneWidget);
        }
        expect(find.textContaining(dealt.secretWord), findsNothing);
        await _scrollTap(tester, find.text("I'm ${names[i]} — tap to reveal"));

        // Self-vote excluded and prior selection cleared.
        expect(find.byKey(Key('suspect-option-$voterId')), findsNothing);
        expect(
          find.text('Choose one suspect from the lineup above.'),
          findsOneWidget,
        );

        final targetId = votePlan[voterId]!;
        final targetName = names[int.parse(targetId.split('-').last) - 1];
        await _scrollTap(tester, find.byKey(Key('suspect-option-$targetId')));
        expect(
          find.text('Accusing $targetName — locked votes cannot be changed.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('lock-suspect-button')));
        await tester.pumpAndSettle();
      }

      expect(find.text('VERDICT SEALED'), findsOneWidget);
      expect(find.textContaining(dealt.secretWord), findsNothing);
      await tester.tap(find.byKey(const Key('reveal-verdict-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('accusation-tie-vs-badge')), findsOneWidget);
      expect(find.text('VS'), findsOneWidget);
      expect(find.text('DEADLOCKED AT 2 VOTES EACH'), findsOneWidget);
      expect(find.text('#1'), findsNWidgets(2));
      expect(find.text('#3'), findsNWidgets(2));
      expect(find.textContaining(dealt.secretWord), findsNothing);

      await tester.tap(find.byKey(const Key('unmask-impostor-button')));
      await tester.pumpAndSettle();

      expect(find.text('CASE UNSOLVED · IMPOSTOR WINS'), findsOneWidget);
      expect(
        find.byKey(const Key('impostor-award-best-poker-face')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('impostor-award-most-suspicious-clue')),
        findsOneWidget,
      );
      expect(find.text('BEST POKER FACE'), findsOneWidget);
      expect(find.text('MOST SUSPICIOUS CLUE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unanimous catch + skip guess awards Eagle-Eyed Crew; skip-word redeals to Agent 1',
    (tester) async {
      const names = ['Alex', 'Riya', 'Sam', 'Kabir'];
      await _pumpImpostor(tester, names: names, seed: 12);

      // Reveal first player and skip word & redeal back to Agent 1 of 4.
      await _scrollTap(tester, find.text("I'm Alex — tap to reveal"));
      await _scrollTap(
        tester,
        find.byKey(const Key('skip-word-redeal-button')),
      );
      expect(find.text('Pass the phone to Alex'), findsOneWidget);
      expect(find.byKey(const Key('role-sealed-confirmation')), findsNothing);

      final dealt = await _dealAllRoles(tester, names);
      await tester.tap(find.byKey(const Key('ready-to-vote-button')));
      await tester.pumpAndSettle();

      for (var i = 0; i < names.length; i++) {
        final voterId = 'player-${i + 1}';
        await _scrollTap(tester, find.text("I'm ${names[i]} — tap to reveal"));
        final targetId = voterId == dealt.impostorId
            ? (voterId == 'player-1' ? 'player-2' : 'player-1')
            : dealt.impostorId;
        await _scrollTap(tester, find.byKey(Key('suspect-option-$targetId')));
        await tester.tap(find.byKey(const Key('lock-suspect-button')));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(const Key('reveal-verdict-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('unmask-impostor-button')));
      await tester.pumpAndSettle();

      expect(find.text('FILE A'), findsOneWidget);
      expect(find.text('FILE F'), findsOneWidget);
      await _scrollTap(
        tester,
        find.byKey(const Key('skip-impostor-guess-button')),
      );

      expect(find.text('CASE CLOSED · CREW WINS'), findsOneWidget);
      expect(
        find.byKey(const Key('impostor-award-eagle-eyed-crew')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
