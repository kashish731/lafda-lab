import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/app/party_session_scope.dart';
import 'package:party_games_app/app/router.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/domain/models/game_definition.dart';
import 'package:party_games_app/features/game_library/game_library_screen.dart';
import 'package:party_games_app/features/game_library/widgets/dare_roulette_showcase_card.dart';
import 'package:party_games_app/features/game_library/widgets/impostor_showcase_card.dart';
import 'package:party_games_app/features/game_library/widgets/whos_that_showcase_card.dart';

void main() {
  Widget buildHarness({
    required PartySessionController sessionController,
    required List<String> pushedRoutes,
  }) {
    final router = GoRouter(
      initialLocation: AppRoutes.games,
      routes: [
        GoRoute(
          path: AppRoutes.games,
          builder: (_, _) => const GameLibraryScreen(),
        ),
        GoRoute(
          path: AppRoutes.partySetup,
          builder: (_, _) {
            pushedRoutes.add(AppRoutes.partySetup);
            return const Scaffold(body: Text('ROUTE_PARTY_SETUP'));
          },
        ),
        GoRoute(
          path: AppRoutes.lobby,
          builder: (_, _) {
            pushedRoutes.add(AppRoutes.lobby);
            return const Scaffold(body: Text('ROUTE_LOBBY'));
          },
        ),
      ],
    );
    return AppFeedbackScope(
      controller: AppFeedbackController(enablePlatformAudio: false),
      child: PartySessionScope(
        controller: sessionController,
        child: MaterialApp.router(theme: AppTheme.dark(), routerConfig: router),
      ),
    );
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      240,
      scrollable: find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Game Library renders three distinct card types on narrow 360x640 phone',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildHarness(
          sessionController: PartySessionController(),
          pushedRoutes: [],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DareRouletteShowcaseCard), findsOneWidget);
      await scrollTo(tester, find.byType(WhosThatShowcaseCard));
      expect(find.byType(WhosThatShowcaseCard), findsOneWidget);
      await scrollTo(tester, find.byType(ImpostorShowcaseCard));
      expect(find.byType(ImpostorShowcaseCard), findsOneWidget);
      expect(find.text('CASE FILE #03 · EYES ONLY'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'World filter pills isolate worlds and update bottom launch CTA',
    (tester) async {
      tester.view.physicalSize = const Size(840, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final session = PartySessionController();
      final pushed = <String>[];
      await tester.pumpWidget(
        buildHarness(sessionController: session, pushedRoutes: pushed),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('library-filter-impostor')));
      await tester.pumpAndSettle();
      expect(find.byType(ImpostorShowcaseCard), findsOneWidget);
      expect(find.byType(DareRouletteShowcaseCard), findsNothing);
      expect(find.text('PLAY THE IMPOSTOR'), findsOneWidget);

      await tester.tap(find.byKey(const Key('library-filter-dareRoulette')));
      await tester.pumpAndSettle();
      expect(find.byType(DareRouletteShowcaseCard), findsOneWidget);
      expect(find.text('PLAY DARE ROULETTE'), findsOneWidget);

      await tester.tap(find.byKey(const Key('library-filter-all')));
      await tester.pumpAndSettle();
      expect(find.byType(DareRouletteShowcaseCard), findsOneWidget);
      expect(find.byType(WhosThatShowcaseCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Themed preview sheet launches Party Setup when crew is under 3',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final session = PartySessionController();
      final pushed = <String>[];
      await tester.pumpWidget(
        buildHarness(sessionController: session, pushedRoutes: pushed),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('library-preview-dareRoulette')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('game-preview-sheet-dareRoulette')),
        findsOneWidget,
      );

      final launchBtn = find.byKey(
        const Key('game-preview-launch-dareRoulette'),
      );
      await tester.ensureVisible(launchBtn);
      await tester.tap(launchBtn);
      await tester.pumpAndSettle();

      expect(session.session.selectedGameId, GameId.dareRoulette);
      expect(pushed, [AppRoutes.partySetup]);
    },
  );

  testWidgets(
    'Direct play routes straight to Lobby with selected game when crew ready',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final session = PartySessionController()
        ..addPlayer('Riya')
        ..addPlayer('Kabir')
        ..addPlayer('Meera');
      final pushed = <String>[];
      await tester.pumpWidget(
        buildHarness(sessionController: session, pushedRoutes: pushed),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('library-filter-impostor')));
      await tester.pumpAndSettle();
      final playImpostor = find.byKey(const Key('library-play-impostor'));
      await scrollTo(tester, playImpostor);
      await tester.tap(playImpostor);
      await tester.pumpAndSettle();

      expect(session.session.selectedGameId, GameId.impostor);
      expect(pushed, [AppRoutes.lobby]);
    },
  );
}
