import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/domain/models/dare_category.dart';
import 'package:party_games_app/domain/models/group_reaction.dart';
import 'package:party_games_app/domain/models/player.dart';
import 'package:party_games_app/domain/models/prompts.dart';
import 'package:party_games_app/features/gameplay/dare_roulette/widgets/dare_challenge_view.dart';
import 'package:party_games_app/features/gameplay/dare_roulette/widgets/dare_reveal_view.dart';
import 'package:party_games_app/features/gameplay/dare_roulette/widgets/group_reaction_view.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  const player = Player(id: 'p1', nickname: 'Riya', avatarIndex: 1);

  testWidgets(
    'DareRevealView and DareChallengeView show timer ONLY for timed dares',
    (tester) async {
      const timedDare = DarePrompt(
        id: 't1',
        category: DareCategory.funny,
        text: 'Do a 15-second acceptance speech.',
        durationSeconds: 15,
      );
      const untimedDare = DarePrompt(
        id: 'u1',
        category: DareCategory.chill,
        text: 'Give a dramatic intro to your neighbour.',
      );

      // Timed dare shows duration badge and timer panel.
      await tester.pumpWidget(
        _wrap(
          const DareRevealView(
            player: player,
            dare: timedDare,
            canReroll: true,
          ),
        ),
      );
      expect(find.byKey(const Key('dare-duration-badge')), findsOneWidget);
      expect(find.text('15s timed'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(const DareChallengeView(player: player, dare: timedDare)),
      );
      expect(find.byKey(const Key('challenge-timer-panel')), findsOneWidget);
      expect(find.text('0:15'), findsOneWidget);

      await tester.tap(find.byKey(const Key('challenge-timer-toggle')));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('0:13'), findsOneWidget);

      await tester.tap(find.byKey(const Key('challenge-timer-reset')));
      await tester.pump();
      expect(find.text('0:15'), findsOneWidget);

      // Untimed dare hides both duration badge and timer panel.
      await tester.pumpWidget(
        _wrap(
          const DareRevealView(
            player: player,
            dare: untimedDare,
            canReroll: false,
          ),
        ),
      );
      expect(find.byKey(const Key('dare-duration-badge')), findsNothing);

      await tester.pumpWidget(
        _wrap(const DareChallengeView(player: player, dare: untimedDare)),
      );
      expect(find.byKey(const Key('challenge-timer-panel')), findsNothing);
    },
  );

  testWidgets('GroupReactionView emits selected reaction or skip cleanly', (
    tester,
  ) async {
    GroupReaction? chosen;
    var skipped = false;

    await tester.pumpWidget(
      _wrap(
        GroupReactionView(
          player: player,
          onSelectReaction: (r) => chosen = r,
          onSkipReaction: () => skipped = true,
        ),
      ),
    );

    expect(find.text('LEGENDARY'), findsOneWidget);
    expect(find.text('ICONIC'), findsOneWidget);
    expect(find.text('CHAOTIC'), findsOneWidget);

    await tester.tap(find.byKey(const Key('reaction-legendary')));
    await tester.pump();
    expect(chosen, GroupReaction.legendary);

    await tester.tap(find.byKey(const Key('skip-reaction-button')));
    await tester.pump();
    expect(skipped, isTrue);
  });
}
