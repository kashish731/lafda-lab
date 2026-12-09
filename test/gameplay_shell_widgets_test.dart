import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/domain/models/party_mood.dart';
import 'package:party_games_app/domain/models/player.dart';
import 'package:party_games_app/features/gameplay/shared/pass_phone_curtain.dart';
import 'package:party_games_app/features/gameplay/shared/prompt_card.dart';
import 'package:party_games_app/features/gameplay/shared/round_header.dart';

Widget wrapWithTheme(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('RoundHeader displays round progress and mood label', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithTheme(
        const RoundHeader(
          currentRound: 2,
          totalRounds: 5,
          mood: PartyMood.cheeky,
        ),
      ),
    );

    expect(find.text('Round 2 of 5'), findsOneWidget);
    expect(find.text('Cheeky vibe'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, closeTo(0.4, 0.001));
  });

  testWidgets('PromptCard renders prompt, kicker, and invokes onSkip', (
    tester,
  ) async {
    var skipped = false;
    await tester.pumpWidget(
      wrapWithTheme(
        PromptCard(
          kicker: 'CHEEKY PROMPT',
          prompt: 'Who is most likely to accidentally become a meme?',
          onSkip: () => skipped = true,
        ),
      ),
    );

    expect(find.text('CHEEKY PROMPT'), findsOneWidget);
    expect(
      find.text('Who is most likely to accidentally become a meme?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Skip prompt'));
    await tester.pump();
    expect(skipped, isTrue);
  });

  testWidgets('PassPhoneCurtain conceals turn until player taps reveal', (
    tester,
  ) async {
    var revealed = false;
    const nextPlayer = Player(id: 'p1', nickname: 'Priya');

    await tester.pumpWidget(
      wrapWithTheme(
        PassPhoneCurtain(
          nextPlayer: nextPlayer,
          onReady: () => revealed = true,
        ),
      ),
    );

    expect(find.text('Pass the phone to Priya'), findsOneWidget);
    await tester.tap(find.text("I'm Priya — tap to reveal"));
    await tester.pump();
    expect(revealed, isTrue);
  });
}
