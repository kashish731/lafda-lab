import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app.dart';
import 'package:party_games_app/app/app_config.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/core/widgets/app_state_views.dart';
import 'package:party_games_app/core/widgets/party_brand_mark.dart';
import 'package:party_games_app/data/local/game_deck_repository.dart';
import 'package:party_games_app/features/gameplay/shared/countdown_timer_card.dart';
import 'package:party_games_app/features/gameplay/shared/game_recap_actions.dart';
import 'package:party_games_app/features/settings/settings_screen.dart';

class _CountingAssetBundle extends CachingAssetBundle {
  _CountingAssetBundle(this._delegate);

  final AssetBundle _delegate;
  final Map<String, int> loadCounts = {};

  @override
  Future<ByteData> load(String key) => _delegate.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    loadCounts[key] = (loadCounts[key] ?? 0) + 1;
    return _delegate.loadString(key, cache: false);
  }
}

void _useSmallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> _scrollListTo(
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
  group('AppFeedbackController', () {
    test('respects sound and haptics toggles independently', () {
      final sounds = <String>[];
      final haptics = <FeedbackHapticKind>[];
      var now = DateTime(2026, 1, 1, 12, 0, 0);

      final controller = AppFeedbackController(
        enablePlatformAudio: false,
        onSoundPlayed: (path, _) => sounds.add(path),
        onHapticTriggered: haptics.add,
        clock: () => now,
      );

      controller.playButtonTap();
      expect(sounds, ['sounds/button_tap.wav']);
      expect(haptics, [FeedbackHapticKind.lightImpact]);

      // Mute sound -> haptics continue, sound stops.
      controller.setSoundEnabled(false);
      sounds.clear();
      haptics.clear();
      controller.playVoteLocked();
      expect(sounds, isEmpty);
      expect(haptics, [FeedbackHapticKind.lightImpact]);

      // Disable haptics -> neither fires.
      controller.setHapticsEnabled(false);
      haptics.clear();
      controller.playGameComplete();
      expect(sounds, isEmpty);
      expect(haptics, isEmpty);

      // Re-enable sound -> plays select chime once and resumes audio.
      controller.setSoundEnabled(true);
      expect(sounds, ['sounds/select_pop.wav']);
      sounds.clear();

      // Throttle spin ticks within 48ms.
      controller.playSpinTick();
      now = now.add(const Duration(milliseconds: 20));
      controller.playSpinTick();
      now = now.add(const Duration(milliseconds: 50));
      controller.playSpinTick();
      expect(sounds, ['sounds/spin_tick.wav', 'sounds/spin_tick.wav']);

      controller.dispose();
      sounds.clear();
      controller.playReveal();
      expect(sounds, isEmpty);
    });
  });

  group('GameDeckRepository caching', () {
    test(
      'reads each static JSON deck asset only once across repeated calls',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        final bundle = _CountingAssetBundle(rootBundle);
        final repo = GameDeckRepository(bundle: bundle);

        final wt1 = await repo.loadWhosThatPrompts();
        final wt2 = await repo.loadWhosThatPrompts();
        final dr1 = await repo.loadDarePrompts();
        final dr2 = await repo.loadDarePrompts();
        final imp1 = await repo.loadImpostorPacks();
        final imp2 = await repo.loadImpostorPacks();

        expect(identical(wt1, wt2), isTrue);
        expect(identical(dr1, dr2), isTrue);
        expect(identical(imp1, imp2), isTrue);
        expect(bundle.loadCounts[GameDeckRepository.whosThatAsset], 1);
        expect(bundle.loadCounts[GameDeckRepository.dareRouletteAsset], 1);
        expect(bundle.loadCounts[GameDeckRepository.impostorAsset], 1);
      },
    );
  });

  group('Shared UI components & branding', () {
    testWidgets(
      'PartyBrandMark and SettingsScreen display LAFDA LAB branding',
      (tester) async {
        final feedback = AppFeedbackController(enablePlatformAudio: false);
        addTearDown(feedback.dispose);

        await tester.pumpWidget(
          AppFeedbackScope(
            controller: feedback,
            child: MaterialApp(
              theme: AppTheme.dark(),
              home: const Column(
                children: [
                  PartyBrandMark(),
                  Expanded(child: SettingsScreen()),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(AppConfig.appName, 'LAFDA LAB');
        expect(AppConfig.tagline, 'Where chaos becomes a core memory.');
        expect(find.text('LAFDA LAB'), findsWidgets);
        expect(find.textContaining('AfterHours'), findsNothing);
        expect(find.textContaining('Working title'), findsNothing);

        // Toggle sound & haptics live.
        await tester.tap(find.byKey(const Key('settings-sound-toggle')));
        await tester.tap(find.byKey(const Key('settings-haptics-toggle')));
        await tester.pumpAndSettle();

        expect(feedback.soundEnabled, isFalse);
        expect(feedback.hapticsEnabled, isFalse);
      },
    );

    testWidgets('AppLoadingState renders indicator and friendly label', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: const Scaffold(body: AppLoadingState(message: 'Warming up...')),
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Warming up...'), findsOneWidget);
    });

    testWidgets('AppErrorState, AppEmptyState, CountdownTimerCard, and '
        'GameRecapActions render and handle interactions cleanly', (
      tester,
    ) async {
      var retried = false;
      var emptyAction = false;
      var replayed = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: ListView(
              children: [
                AppErrorState(
                  title: 'Deck unavailable',
                  message: 'Please try again.',
                  onRetry: () => retried = true,
                ),
                AppEmptyState(
                  icon: Icons.group_add_rounded,
                  title: 'No players yet',
                  message: 'Add at least 3 nicknames.',
                  actionLabel: 'Add friend',
                  onAction: () => emptyAction = true,
                ),
                const CountdownTimerCard(
                  durationSeconds: 10,
                  valueKey: Key('shared-timer-value'),
                  toggleKey: Key('shared-timer-toggle'),
                  resetKey: Key('shared-timer-reset'),
                ),
                GameRecapActions(
                  playAgainLabel: 'Play again',
                  onPlayAgain: () => replayed = true,
                  onBackToLobby: () {},
                  onEndParty: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _scrollListTo(tester, find.text('Try again'), 200);
      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);

      await _scrollListTo(tester, find.text('Add friend'), 200);
      await tester.tap(find.text('Add friend'));
      expect(emptyAction, isTrue);

      await _scrollListTo(
        tester,
        find.byKey(const Key('shared-timer-toggle')),
        200,
      );
      expect(find.text('0:10'), findsOneWidget);
      await tester.tap(find.byKey(const Key('shared-timer-toggle')));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('0:08'), findsOneWidget);
      await tester.tap(find.byKey(const Key('shared-timer-reset')));
      await tester.pump();
      expect(find.text('0:10'), findsOneWidget);

      await _scrollListTo(tester, find.text('Play again'), 200);
      await tester.tap(find.text('Play again'));
      expect(replayed, isTrue);
    });
  });

  group('End-to-end QA journeys on 360x640', () {
    testWidgets(
      '8-player full group flows from Home -> Settings -> Party Setup -> Lobby '
      '-> Game exit confirmation (preserving crew) without overflow',
      (tester) async {
        _useSmallPhone(tester);
        await tester.pumpWidget(
          const PartyGamesApp(enablePlatformAudio: false),
        );
        await tester.pumpAndSettle();

        // Branding & tagline present.
        expect(find.text('LAFDA LAB'), findsOneWidget);

        // Journey F: toggle Settings audio/haptics and verify persistence in-app.
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('settings-sound-toggle')));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<SwitchListTile>(
                find.byKey(const Key('settings-sound-toggle')),
              )
              .value,
          isFalse,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Journey B: Start a party with 8 players.
        await _scrollListTo(tester, find.text('START A PARTY'), 200);
        await tester.tap(find.text('START A PARTY'));
        await tester.pumpAndSettle();

        await _scrollListTo(
          tester,
          find.byKey(const Key('nickname-field')),
          200,
        );
        const eightNames = [
          'Aarav',
          'Diya',
          'Kabir',
          'Meera',
          'Rohan',
          'Sana',
          'Vikram',
          'Zoya',
        ];
        for (final name in eightNames) {
          await tester.enterText(find.byKey(const Key('nickname-field')), name);
          await tester.tap(find.widgetWithText(OutlinedButton, 'Add'));
          await tester.pumpAndSettle();
        }

        await tester.tap(find.text('Continue to lobby'));
        await tester.pumpAndSettle();

        expect(find.textContaining('8 players'), findsOneWidget);

        // Launch Who's That? and exit via confirmation dialog -> crew stays intact.
        await tester.tap(find.text('Next: How to play'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Start Round 1'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Leave game'));
        await tester.pumpAndSettle();
        expect(find.text('Leave current game?'), findsOneWidget);
        await tester.tap(find.text('Back to lobby'));
        await tester.pumpAndSettle();

        expect(find.textContaining('8 players'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
