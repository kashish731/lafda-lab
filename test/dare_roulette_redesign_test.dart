import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/app/party_session_scope.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/data/local/game_deck_repository.dart';
import 'package:party_games_app/domain/games/bottle_spin_math.dart';
import 'package:party_games_app/domain/models/dare_category.dart';
import 'package:party_games_app/domain/models/prompts.dart';
import 'package:party_games_app/features/gameplay/dare_roulette/bottle_spin_physics.dart';
import 'package:party_games_app/features/gameplay/dare_roulette/dare_roulette_screen.dart';
import 'package:party_games_app/features/gameplay/dare_roulette/widgets/bottle_painter.dart';

class _TestDareRepo extends GameDeckRepository {
  @override
  Future<List<DarePrompt>> loadDarePrompts() async => const [
    DarePrompt(
      id: 'td1',
      category: DareCategory.funny,
      text: 'Give an acceptance speech for winning Most Dramatic Nap.',
      durationSeconds: 15,
    ),
    DarePrompt(
      id: 'td2',
      category: DareCategory.funny,
      text: 'Do a slow-motion movie walk across the room.',
      durationSeconds: 20,
    ),
    DarePrompt(
      id: 'td3',
      category: DareCategory.funny,
      text: 'Narrate what someone else does in a sports announcer voice.',
    ),
    DarePrompt(
      id: 'td4',
      category: DareCategory.funny,
      text: 'Speak exclusively in rhymes until the next spin.',
    ),
  ];
}

Widget _wrapDareScreen({
  required PartySessionController session,
  required AppFeedbackController feedback,
  required Random random,
}) {
  return AppFeedbackScope(
    controller: feedback,
    child: PartySessionScope(
      controller: session,
      child: MaterialApp(
        theme: AppTheme.dark(),
        home: DareRouletteScreen(
          repository: _TestDareRepo(),
          random: random,
          spinDuration: const Duration(milliseconds: 280),
          cardFlipDuration: const Duration(milliseconds: 100),
        ),
      ),
    ),
  );
}

void main() {
  group('RealisticBottleSpinCurve & BottleSpinTelemetry', () {
    const curve = RealisticBottleSpinCurve();

    test('pins endpoints exactly at 0.0 and 1.0 with bounded settle', () {
      expect(curve.transform(0.0), 0.0);
      expect(curve.transform(1.0), 1.0);

      for (var i = 1; i < 100; i++) {
        final t = i / 100.0;
        final v = curve.transform(t);
        expect(v, greaterThan(0.0));
        expect(v, lessThanOrEqualTo(1.015));
      }

      // Faster speed early in the coast than near the end of friction decay.
      final earlyDelta = curve.transform(0.25) - curve.transform(0.15);
      final lateDelta = curve.transform(0.85) - curve.transform(0.75);
      expect(earlyDelta, greaterThan(lateDelta * 2.5));
    });

    test('telemetry rests cleanly at boundaries and under reducedMotion', () {
      for (final sample in [
        BottleSpinTelemetry.sample(
          t: 0.4,
          curve: curve,
          isSpinning: false,
          reducedMotion: false,
        ),
        BottleSpinTelemetry.sample(
          t: 0.4,
          curve: curve,
          isSpinning: true,
          reducedMotion: true,
        ),
        BottleSpinTelemetry.sample(
          t: 0.0,
          curve: curve,
          isSpinning: true,
          reducedMotion: false,
        ),
        BottleSpinTelemetry.sample(
          t: 1.0,
          curve: curve,
          isSpinning: true,
          reducedMotion: false,
        ),
      ]) {
        expect(sample.normalizedSpeed, 0.0);
        expect(sample.wobbleOffset, Offset.zero);
        expect(sample.wobbleScaleX, 1.0);
      }

      final mid = BottleSpinTelemetry.sample(
        t: 0.16,
        curve: curve,
        isSpinning: true,
        reducedMotion: false,
      );
      expect(mid.normalizedSpeed, greaterThan(0.3));
      expect(mid.wobbleOffset.distance, lessThanOrEqualTo(3.0));
    });
  });

  testWidgets('PartyBottlePainter default parameters remain compatible', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 80,
            height: 180,
            child: CustomPaint(painter: PartyBottlePainter()),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  for (final (count, seed) in [(3, 2), (6, 11), (8, 29)]) {
    testWidgets(
      'bottle final visual orientation matches revealed player ($count players, seed $seed)',
      (tester) async {
        tester.view.physicalSize = const Size(412 * 2, 860 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        final session = PartySessionController();
        for (var i = 0; i < count; i++) {
          session.addPlayer('P$i', avatarIndex: i);
        }
        session.selectDareCategory(DareCategory.funny);
        final feedback = AppFeedbackController(enablePlatformAudio: false);
        addTearDown(() {
          session.dispose();
          feedback.dispose();
        });

        await tester.pumpWidget(
          _wrapDareScreen(
            session: session,
            feedback: feedback,
            random: Random(seed),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('spin-bottle-button')));
        await tester.pumpAndSettle();

        final transform = tester.widget<Transform>(
          find.byKey(const Key('bottle-transform')),
        );
        final visualAngle = atan2(
          transform.transform.entry(1, 0),
          transform.transform.entry(0, 0),
        );
        final pointedIndex = BottleSpinMath.pointedPlayerIndex(
          visualAngle,
          count,
        );
        final expectedName = session.roster.players[pointedIndex].nickname;
        expect(find.text('${expectedName.toUpperCase()}!'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'flicking the glass bottle triggers a spin and shows live status',
    (tester) async {
      tester.view.physicalSize = const Size(412 * 2, 860 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final session = PartySessionController();
      for (final name in ['Riya', 'Kabir', 'Maya', 'Dev']) {
        session.addPlayer(name);
      }
      final feedback = AppFeedbackController(enablePlatformAudio: false);
      addTearDown(() {
        session.dispose();
        feedback.dispose();
      });

      await tester.pumpWidget(
        _wrapDareScreen(
          session: session,
          feedback: feedback,
          random: Random(5),
        ),
      );
      await tester.pumpAndSettle();

      await tester.fling(
        find.byKey(const Key('bottle-transform')),
        const Offset(180, 0),
        800,
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('SPINNING...'), findsOneWidget);
      expect(find.text('LIVE'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('THE BOTTLE HAS CHOSEN...'), findsOneWidget);
    },
  );

  testWidgets(
    'full Dare Roulette loop renders cleanly on compact 360x640 with recap log',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      final session = PartySessionController();
      for (var i = 0; i < 6; i++) {
        session.addPlayer('Player$i', avatarIndex: i);
      }
      session.selectDareCategory(DareCategory.funny);
      final feedback = AppFeedbackController(enablePlatformAudio: false);
      addTearDown(() {
        session.dispose();
        feedback.dispose();
      });

      await tester.pumpWidget(
        _wrapDareScreen(
          session: session,
          feedback: feedback,
          random: Random(9),
        ),
      );
      await tester.pumpAndSettle();

      // Spin -> reveal -> mystery -> dare reveal -> reroll -> accept -> complete -> reaction -> recap.
      await tester.tap(find.byKey(const Key('spin-bottle-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('pick-fate-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('mystery-card-1')));
      await tester.pumpAndSettle();
      expect(find.text('1 REROLL LEFT'), findsOneWidget);

      await tester.tap(find.byKey(const Key('reroll-dare-button')));
      await tester.pumpAndSettle();
      expect(find.text('REROLL USED'), findsOneWidget);

      await tester.tap(find.byKey(const Key('accept-dare-button')));
      await tester.pumpAndSettle();
      expect(find.text('STAGE IS YOURS'), findsOneWidget);

      await tester.tap(find.byKey(const Key('complete-dare-button')));
      await tester.pumpAndSettle();
      expect(find.text('CROWD VERDICT'), findsOneWidget);

      await tester.tap(find.byKey(const Key('reaction-legendary')));
      await tester.pumpAndSettle();
      expect(find.text('RATED LEGENDARY'), findsOneWidget);

      await tester.tap(find.byKey(const Key('dare-recap-button')));
      await tester.pumpAndSettle();
      expect(find.text('ROULETTE RECAP'), findsOneWidget);
      expect(find.text('ROUND LOG'), findsOneWidget);
      expect(find.text('SCOREBOARD'), findsOneWidget);
    },
  );
}
