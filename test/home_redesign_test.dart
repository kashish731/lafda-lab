import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app_config.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/night_recap_controller.dart';
import 'package:party_games_app/app/night_recap_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/app/party_session_scope.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/domain/models/game_definition.dart';
import 'package:party_games_app/domain/models/night_recap.dart';
import 'package:party_games_app/features/home/home_screen.dart';
import 'package:party_games_app/features/home/widgets/hero_party_artwork.dart';

void main() {
  Widget buildIsolatedHome({required NightRecapController recap}) {
    return AppFeedbackScope(
      controller: AppFeedbackController(enablePlatformAudio: false),
      child: NightRecapScope(
        controller: recap,
        child: PartySessionScope(
          controller: PartySessionController(),
          child: MaterialApp(theme: AppTheme.dark(), home: const HomeScreen()),
        ),
      ),
    );
  }

  testWidgets(
    'Home displays Night Recap vault preview and updates reactively',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final recap = NightRecapController();
      await tester.pumpWidget(buildIsolatedHome(recap: recap));
      await tester.pumpAndSettle();

      expect(find.text(AppConfig.tagline), findsOneWidget);

      final cardFinder = find.byKey(const Key('home-night-recap-card'));
      await tester.scrollUntilVisible(cardFinder, 250);
      expect(cardFinder, findsOneWidget);
      expect(find.text('Your hall of fame awaits'), findsOneWidget);
      expect(find.text('OPEN VAULT'), findsOneWidget);

      // Recording a completed game refreshes Home automatically via maybeOf().
      recap.recordEntry(
        GameRecapEntry(
          id: 'entry-1',
          gameId: GameId.dareRoulette,
          playedAt: DateTime(2026, 12, 10),
          playerNames: const ['Riya', 'Kabir', 'Meera'],
          roundsPlayed: 4,
          headline: '4 spins completed',
          highlight: 'Kabir nailed the movie monologue',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Tonight's highlight reel"), findsOneWidget);
      expect(find.text('VIEW RECAP'), findsOneWidget);
      expect(find.text('Kabir nailed the movie monologue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Home mood selection highlights featured game with TOP PICK badge',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildIsolatedHome(recap: NightRecapController()));
      await tester.pumpAndSettle();

      final moodTile = find.byKey(const Key('home-mood-unhinged'));
      await tester.scrollUntilVisible(moodTile, 200);
      await tester.tap(moodTile);
      await tester.pumpAndSettle();

      expect(find.text('ACTIVE'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('home-game-dareRoulette')),
        220,
      );
      expect(find.text('TOP PICK'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('HeroPartyArtwork ticks safely when ambientMotion is enabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Center(child: HeroPartyArtwork(ambientMotion: true)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 1200));
    expect(tester.takeException(), isNull);
  });
}
