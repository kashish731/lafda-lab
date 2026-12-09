import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app.dart';
import 'package:party_games_app/app/app_config.dart';

/// Renders at a typical Android phone size (411 x 914 logical pixels).
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

Future<void> addNickname(WidgetTester tester, String nickname) async {
  await tester.enterText(find.byKey(const Key('nickname-field')), nickname);
  await tester.tap(find.widgetWithText(OutlinedButton, 'Add'));
  await tester.pumpAndSettle();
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

void main() {
  testWidgets('Home renders brand, hero, moods filter, CTA, and three games', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const PartyGamesApp(enablePlatformAudio: false));
    await tester.pumpAndSettle();

    expect(find.text(AppConfig.appName), findsOneWidget);
    expect(find.text("Who's ready to cause a little chaos?"), findsOneWidget);
    expect(find.text('START A PARTY'), findsOneWidget);

    // Explore Moods filters the lineup live.
    final brainGamesTile = find.byKey(const Key('home-mood-brainGames'));
    await scrollCurrentList(tester, brainGamesTile, 200);
    await tester.tap(brainGamesTile);
    await tester.pumpAndSettle();

    expect(find.text('Vibe set to Brain Games'), findsOneWidget);
    await scrollCurrentList(tester, find.text('The Impostor'), 200);
    expect(find.text('The Impostor'), findsOneWidget);
    expect(find.text('Dare Roulette'), findsNothing);

    // Reset filter restores all three games.
    await scrollCurrentList(tester, find.text('Show all'), -200);
    await tester.tap(find.text('Show all'));
    await tester.pumpAndSettle();

    for (final title in ["Who's That?", 'Dare Roulette', 'The Impostor']) {
      await scrollCurrentList(tester, find.text(title), 200);
      expect(find.text(title), findsOneWidget);
    }
  });

  testWidgets('Party setup supports edit/host/3–8 rules and flows to Lobby '
      'and Game Instructions', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const PartyGamesApp(enablePlatformAudio: false));
    await tester.pumpAndSettle();

    await tester.tap(find.text('START A PARTY'));
    await tester.pumpAndSettle();

    expect(find.text('Pass the Phone'), findsOneWidget);
    expect(find.text('Everyone Has a Phone'), findsOneWidget);
    expect(find.text('Local Wi-Fi · No account'), findsOneWidget);

    FilledButton continueButton() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continue to lobby'),
    );
    expect(continueButton().onPressed, isNull);

    await scrollCurrentList(
      tester,
      find.byKey(const Key('roster-status')),
      200,
    );
    expect(find.textContaining('Add 3 more players'), findsOneWidget);

    await scrollCurrentList(
      tester,
      find.byKey(const Key('nickname-field')),
      -200,
    );
    await addNickname(tester, 'Sam');
    expect(find.text('HOST'), findsOneWidget);

    // Edit Sam's nickname to Sammy via the edit sheet.
    await tester.tap(find.byTooltip('Edit Sam'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('edit-player-nickname-field')),
      'Sammy',
    );
    await tester.tap(find.byKey(const Key('save-player-button')));
    await tester.pumpAndSettle();
    expect(find.text('Sammy'), findsOneWidget);

    await addNickname(tester, 'Priya');
    expect(continueButton().onPressed, isNull);

    // Duplicate nicknames are rejected.
    await addNickname(tester, 'sammy');
    expect(find.textContaining('That nickname is taken'), findsOneWidget);

    // 3rd player unlocks the lobby button.
    await addNickname(tester, 'Jo');
    expect(continueButton().onPressed, isNotNull);

    // Fill up to 8 players and verify the cap.
    for (final name in ['Ana', 'Ben', 'Cy', 'Dee', 'Eli']) {
      await addNickname(tester, name);
    }
    await scrollCurrentList(
      tester,
      find.byKey(const Key('roster-status')),
      200,
    );
    expect(find.textContaining('Full house'), findsOneWidget);
    await scrollCurrentList(tester, find.text('8 / 8'), -200);
    expect(find.text('8 / 8'), findsOneWidget);

    // Removing a player re-opens a slot.
    await scrollCurrentList(tester, find.byTooltip('Remove Eli'), 200);
    await tester.tap(find.byTooltip('Remove Eli'));
    await tester.pumpAndSettle();
    await scrollCurrentList(
      tester,
      find.byKey(const Key('roster-status')),
      200,
    );
    expect(find.text('7 players ready. Nice crew.'), findsOneWidget);

    // Continue to Lobby.
    await tester.tap(find.widgetWithText(FilledButton, 'Continue to lobby'));
    await tester.pumpAndSettle();

    expect(find.text('Party lobby'), findsOneWidget);
    expect(find.text("Tonight's crew · 7"), findsOneWidget);
    expect(find.text('Sammy'), findsOneWidget);

    // Pick The Impostor and Chaotic vibe.
    final impostorCard = find.byKey(const Key('lobby-game-impostor'));
    await scrollCurrentList(tester, impostorCard, 200);
    await tester.tap(impostorCard);
    await tester.pumpAndSettle();

    final chaoticMood = find.byKey(const Key('lobby-mood-chaotic'));
    await scrollCurrentList(tester, chaoticMood, 200);
    await tester.tap(chaoticMood);
    await tester.pumpAndSettle();

    // Advance to Game Instructions.
    await tester.tap(find.text('Next: How to play'));
    await tester.pumpAndSettle();

    expect(find.text('How to play'), findsOneWidget);
    expect(find.text('The Impostor'), findsOneWidget);
    expect(find.text('7 players'), findsOneWidget);
    expect(find.text('Chaotic vibe'), findsOneWidget);

    final startButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Start Round 1'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(startButton.onPressed, isNotNull);

    // Navigate back to Lobby, then Edit back to Party Setup with roster intact.
    await tester.tap(find.text('Change game or vibe'));
    await tester.pumpAndSettle();
    expect(find.text('Party lobby'), findsOneWidget);

    await scrollCurrentList(tester, find.text('Edit'), -200);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('7 / 8'), findsOneWidget);
  });

  testWidgets('Game library and live Settings toggles work from Home', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(const PartyGamesApp(enablePlatformAudio: false));
    await tester.pumpAndSettle();

    await scrollCurrentList(tester, find.text('See all'), 200);
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    expect(find.text('Games'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await scrollCurrentList(tester, find.byTooltip('Settings'), -200);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('PRIVACY'), findsOneWidget);

    // Sound toggle is live and interactive.
    final soundFinder = find.byKey(const Key('settings-sound-toggle'));
    expect(tester.widget<SwitchListTile>(soundFinder).value, isTrue);
    await tester.tap(soundFinder);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(soundFinder).value, isFalse);
  });
}
