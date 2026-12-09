import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/night_recap_controller.dart';
import 'package:party_games_app/app/night_recap_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/data/local/app_preferences_repository.dart';
import 'package:party_games_app/domain/models/dare_category.dart';
import 'package:party_games_app/domain/models/game_definition.dart';
import 'package:party_games_app/domain/models/night_recap.dart';
import 'package:party_games_app/domain/models/party_mood.dart';
import 'package:party_games_app/features/recap/night_recap_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SharedPreferencesRepository', () {
    test(
      'persists and reloads sound, haptics, mood, dare category, and recap',
      () async {
        SharedPreferences.setMockInitialValues({});
        final repo = SharedPreferencesRepository();

        final initial = await repo.load();
        expect(initial.soundEnabled, isTrue);
        expect(initial.hapticsEnabled, isTrue);
        expect(initial.defaultMood, PartyMood.chill);
        expect(initial.defaultDareCategory, DareCategory.funny);
        expect(initial.nightRecapJson, isNull);

        await repo.setSoundEnabled(false);
        await repo.setHapticsEnabled(false);
        await repo.setDefaultMood(PartyMood.chaotic);
        await repo.setDefaultDareCategory(DareCategory.cheeky);
        await repo.saveNightRecapJson('[{"id":"test"}]');

        // Fresh instance simulates a cold app restart.
        final reloadedRepo = SharedPreferencesRepository();
        final saved = await reloadedRepo.load();
        expect(saved.soundEnabled, isFalse);
        expect(saved.hapticsEnabled, isFalse);
        expect(saved.defaultMood, PartyMood.chaotic);
        expect(saved.defaultDareCategory, DareCategory.cheeky);
        expect(saved.nightRecapJson, '[{"id":"test"}]');

        await reloadedRepo.clearNightRecap();
        expect((await reloadedRepo.load()).nightRecapJson, isNull);
      },
    );
  });

  group('NightRecapController & persistence', () {
    test(
      'records, deduplicates, formats share text, persists, and clears',
      () async {
        final prefs = InMemoryPreferencesRepository();
        final recap = NightRecapController(preferences: prefs);

        final entry1 = GameRecapEntry(
          id: 'wt-1',
          gameId: GameId.whosThat,
          playedAt: DateTime(2026, 12, 9, 21, 0),
          playerNames: const ['Alex', 'Riya', 'Sam'],
          roundsPlayed: 5,
          headline: '5 rounds · 15 secret votes',
          highlight: 'Main Character: Alex',
          awardTitle: 'Main Character',
          awardRecipients: const ['Alex'],
        );
        final entry2 = GameRecapEntry(
          id: 'imp-1',
          gameId: GameId.impostor,
          playedAt: DateTime(2026, 12, 9, 21, 15),
          playerNames: const ['Alex', 'Riya', 'Sam', 'Jo'],
          roundsPlayed: 1,
          headline: 'Crew caught Riya!',
          highlight: 'Secret word: Shawarma (Late-Night Cravings).',
          isCompanionMode: true,
        );

        recap.recordEntry(entry1);
        recap.recordEntry(entry1); // Duplicate ID ignored.
        recap.recordEntry(entry2);

        expect(recap.totalGamesPlayed, 2);
        expect(recap.totalRoundsPlayed, 6);
        expect(recap.countForGame(GameId.whosThat), 1);
        expect(recap.countForGame(GameId.impostor), 1);
        expect(recap.distinctPlayers, ['Alex', 'Riya', 'Sam', 'Jo']);

        final shareText = recap.buildShareableSummary();
        expect(shareText, contains('LAFDA LAB — NIGHT RECAP'));
        expect(shareText, contains('Main Character: Alex'));
        expect(shareText, contains('The Impostor (Wi-Fi): Crew caught Riya!'));

        // Re-hydrate a new controller from persisted JSON.
        final restored = NightRecapController(preferences: prefs);
        restored.hydrateFromJson((await prefs.load()).nightRecapJson);
        expect(restored.totalGamesPlayed, 2);
        expect(restored.entries.first.id, 'imp-1');

        await restored.clearAll();
        expect(restored.isEmpty, isTrue);
        expect((await prefs.load()).nightRecapJson, isNull);

        recap.dispose();
        restored.dispose();
      },
    );

    test('PartySessionController & AppFeedbackController hydrate saved preferences silently', () async {
      final prefs = InMemoryPreferencesRepository();
      final sounds = <String>[];

      final feedback1 = AppFeedbackController(
        enablePlatformAudio: false,
        preferences: prefs,
      );
      final session1 = PartySessionController(preferences: prefs);

      feedback1.setSoundEnabled(false);
      feedback1.setHapticsEnabled(false);
      session1.selectMood(PartyMood.cheeky);
      session1.selectDareCategory(DareCategory.chaotic);

      final loaded = await prefs.load();
      final feedback2 = AppFeedbackController(
        enablePlatformAudio: false,
        onSoundPlayed: (path, _) => sounds.add(path),
        preferences: prefs,
      );
      final session2 = PartySessionController(preferences: prefs);

      feedback2.hydrate(
        soundEnabled: loaded.soundEnabled,
        hapticsEnabled: loaded.hapticsEnabled,
      );
      session2.hydratePreferences(
        mood: loaded.defaultMood,
        dareCategory: loaded.defaultDareCategory,
      );

      expect(sounds, isEmpty, reason: 'Hydrating must stay silent on startup');
      expect(feedback2.soundEnabled, isFalse);
      expect(feedback2.hapticsEnabled, isFalse);
      expect(session2.mood, PartyMood.cheeky);
      expect(session2.dareCategory, DareCategory.chaotic);

      feedback1.dispose();
      feedback2.dispose();
      session1.dispose();
      session2.dispose();
    });
  });

  group('NightRecapScreen & cold-restart Settings widget tests', () {
    testWidgets(
      'NightRecapScreen renders empty, populated, copy, and clear on 360x640',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final prefs = InMemoryPreferencesRepository();
        final recap = NightRecapController(preferences: prefs);
        final feedback = AppFeedbackController(enablePlatformAudio: false);
        addTearDown(() {
          recap.dispose();
          feedback.dispose();
        });

        await tester.pumpWidget(
          AppFeedbackScope(
            controller: feedback,
            child: NightRecapScope(
              controller: recap,
              child: MaterialApp(
                theme: AppTheme.dark(),
                home: const NightRecapScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Empty state first.
        expect(find.text('No memories logged yet'), findsOneWidget);

        // Record a completed game and verify live UI update.
        recap.recordEntry(
          GameRecapEntry(
            id: 'dr-1',
            gameId: GameId.dareRoulette,
            playedAt: DateTime(2026, 12, 9, 22, 0),
            playerNames: const ['Alex', 'Riya', 'Sam'],
            roundsPlayed: 4,
            headline: '3 dares completed · 1 skipped',
            highlight: 'Category: Chaotic · 1 rerolls.',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 game · 4 rounds'), findsOneWidget);
        expect(find.text('3 dares completed · 1 skipped'), findsOneWidget);

        // User-initiated copy.
        await tester.tap(find.byKey(const Key('copy-night-recap-button')));
        await tester.pumpAndSettle();
        expect(find.text('Night recap copied to clipboard!'), findsOneWidget);

        // Confirmed clear returns cleanly to empty state.
        await tester.tap(find.byKey(const Key('clear-recap-icon-button')));
        await tester.pumpAndSettle();
        expect(find.text('Clear Night Recap?'), findsOneWidget);
        await tester.tap(find.byKey(const Key('confirm-clear-recap-button')));
        await tester.pumpAndSettle();

        expect(find.text('No memories logged yet'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Settings toggles persist across simulated cold app restarts', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final prefs = InMemoryPreferencesRepository();

      // First launch: turn off Sound & Haptics in Settings.
      await tester.pumpWidget(
        PartyGamesApp(
          key: const ValueKey('launch-1'),
          enablePlatformAudio: false,
          preferencesRepository: prefs,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-sound-toggle')));
      await tester.tap(find.byKey(const Key('settings-haptics-toggle')));
      await tester.pumpAndSettle();

      // Cold restart with a brand-new PartyGamesApp sharing the same store.
      await tester.pumpWidget(
        PartyGamesApp(
          key: const ValueKey('launch-2'),
          enablePlatformAudio: false,
          preferencesRepository: prefs,
        ),
      );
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
      expect(
        tester
            .widget<SwitchListTile>(
              find.byKey(const Key('settings-haptics-toggle')),
            )
            .value,
        isFalse,
      );

      // Home Night Recap button also works cleanly.
      await tester.tap(find.byKey(const Key('settings-open-recap-tile')));
      await tester.pumpAndSettle();
      expect(find.text('Night Recap'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
