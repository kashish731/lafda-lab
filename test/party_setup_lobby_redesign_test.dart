import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/app/party_session_scope.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/features/lobby/lobby_screen.dart';
import 'package:party_games_app/features/party_setup/party_setup_screen.dart';

void main() {
  testWidgets(
    'Party Setup supports inline avatar swap, animated add, host transfer & undo remove on 360x640',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final session = PartySessionController();
      await tester.pumpWidget(
        AppFeedbackScope(
          controller: AppFeedbackController(enablePlatformAudio: false),
          child: PartySessionScope(
            controller: session,
            child: MaterialApp(
              theme: AppTheme.dark(),
              home: const PartySetupScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> scrollTo(Finder finder) async {
        await tester.scrollUntilVisible(
          finder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
      }

      // Pick DJ avatar (index 4) directly from inline rail and add Riya.
      final djChip = find.byKey(const Key('quick-avatar-4'));
      await scrollTo(djChip);
      await tester.tap(djChip);
      await tester.pumpAndSettle();
      expect(find.text('AVATAR · DJ'), findsOneWidget);

      final field = find.byKey(const Key('nickname-field'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.enterText(field, 'Riya');
      final addBtn = find.widgetWithText(OutlinedButton, 'Add');
      await tester.ensureVisible(addBtn);
      await tester.pumpAndSettle();
      await tester.tap(addBtn);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();
      expect(session.roster.players.single.avatarIndex, 4);

      // Add Kabir and promote him to Host from the redesigned edit sheet.
      await tester.enterText(find.byKey(const Key('nickname-field')), 'Kabir');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Add'));
      await tester.pumpAndSettle();

      final editKabir = find.byTooltip('Edit Kabir');
      await scrollTo(editKabir);
      await tester.tap(editKabir);
      await tester.pumpAndSettle();

      final makeHost = find.text('Make Host');
      await tester.ensureVisible(makeHost);
      await tester.tap(makeHost);
      await tester.pumpAndSettle();
      expect(session.session.hostPlayer?.nickname, 'Kabir');

      // Remove Riya -> feedback banner appears -> Undo restores Riya + avatar 4.
      final removeRiya = find.byTooltip('Remove Riya');
      await scrollTo(removeRiya);
      await tester.tap(removeRiya);
      await tester.pumpAndSettle();
      expect(session.roster.count, 1);

      final undoBtn = find.byKey(const Key('undo-remove-button'));
      await scrollTo(undoBtn);
      await tester.tap(undoBtn);
      await tester.pumpAndSettle();
      expect(session.roster.count, 2);
      expect(
        session.roster.players
            .firstWhere((p) => p.nickname == 'Riya')
            .avatarIndex,
        4,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Lobby handles 3 and 8 players cleanly on 360x640 without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final count in [3, 8]) {
        final session = PartySessionController();
        for (var i = 1; i <= count; i++) {
          session.addPlayer('Player$i');
        }
        await tester.pumpWidget(
          AppFeedbackScope(
            controller: AppFeedbackController(enablePlatformAudio: false),
            child: PartySessionScope(
              controller: session,
              child: MaterialApp(
                theme: AppTheme.dark(),
                home: const LobbyScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text("Tonight's crew · $count"), findsOneWidget);
        expect(find.text('HOST'), findsOneWidget);
        expect(find.byKey(const Key('lobby-hero-stage')), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Lobby quick-start jumps directly into gameplay with transition',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const PartyGamesApp(enablePlatformAudio: false));
      await tester.pumpAndSettle();

      await tester.tap(find.text('START A PARTY'));
      await tester.pumpAndSettle();

      for (final name in ['Riya', 'Kabir', 'Meera']) {
        await tester.enterText(find.byKey(const Key('nickname-field')), name);
        await tester.tap(find.widgetWithText(OutlinedButton, 'Add'));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Continue to lobby'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('lobby-quick-start')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(find.text('Round 1 of 5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
