import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/app/app_feedback_scope.dart';
import 'package:party_games_app/app/night_recap_controller.dart';
import 'package:party_games_app/app/night_recap_scope.dart';
import 'package:party_games_app/app/party_session_controller.dart';
import 'package:party_games_app/app/party_session_scope.dart';
import 'package:party_games_app/core/assets/app_assets.dart';
import 'package:party_games_app/core/feedback/app_feedback.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/data/local/game_deck_repository.dart';
import 'package:party_games_app/domain/models/game_definition.dart';
import 'package:party_games_app/domain/models/night_recap.dart';
import 'package:party_games_app/features/gameplay/impostor/impostor_screen.dart';
import 'package:party_games_app/features/gameplay/shared/countdown_timer_card.dart';
import 'package:party_games_app/features/recap/night_recap_screen.dart';
import 'package:party_games_app/features/recap/widgets/night_recap_analytics.dart';
import 'package:party_games_app/features/settings/settings_screen.dart';

GameRecapEntry _entry({
  required String id,
  required GameId gameId,
  required String headline,
  required String highlight,
  int rounds = 1,
  String? awardTitle,
  List<String> awardRecipients = const [],
}) => GameRecapEntry(
  id: id,
  gameId: gameId,
  playedAt: DateTime(2026, 12, 10, 21, 30),
  playerNames: const ['Alex', 'Riya', 'Sam', 'Kabir'],
  roundsPlayed: rounds,
  headline: headline,
  highlight: highlight,
  awardTitle: awardTitle,
  awardRecipients: awardRecipients,
);

void main() {
  group('Night Recap privacy sanitization & analytics', () {
    test('redacts secret words, contextual hints, private ballots, and legacy plurals', () {
      final legacyWithCategory = _entry(
        id: '1',
        gameId: GameId.impostor,
        headline: 'Crew caught Riya!',
        highlight: 'Secret word: Shawarma (Late-Night Cravings).',
      );
      expect(
        sanitizeRecapHighlight(legacyWithCategory),
        'Category: Late-Night Cravings · Secret word kept sealed.',
      );
      expect(
        sanitizeStoryHeadline(legacyWithCategory),
        'Crew closed the case!',
      );
      expect(
        formatNightRecapText([legacyWithCategory]),
        isNot(contains('Shawarma')),
      );

      final rawWord = _entry(
        id: '2',
        gameId: GameId.impostor,
        headline: 'Riya stole the win!',
        highlight: 'Secret word: Pizza.',
      );
      expect(sanitizeRecapHighlight(rawWord), isNot(contains('Pizza')));
      expect(sanitizeStoryHeadline(rawWord), 'Last-second steal win!');

      final hint = _entry(
        id: '3',
        gameId: GameId.impostor,
        headline: 'Riya escaped!',
        highlight: 'Impostor hint: Crunchy late-night street snack.',
      );
      expect(sanitizeRecapHighlight(hint), isNot(contains('Crunchy')));
      expect(sanitizeStoryHeadline(hint), 'Mystery guest slipped away!');

      final ballot = _entry(
        id: '4',
        gameId: GameId.whosThat,
        headline: '5 rounds · 20 votes',
        highlight: 'Alex voted for Riya.',
      );
      expect(sanitizeRecapHighlight(ballot), 'Anonymous group vote completed.');

      final legacyPlural = _entry(
        id: '5',
        gameId: GameId.dareRoulette,
        headline: '1 dare completed',
        highlight: 'Category: Chaotic · 1 rounds · 1 rerolls.',
      );
      expect(
        sanitizeRecapHighlight(legacyPlural),
        'Category: Chaotic · 1 round · 1 reroll.',
      );
    });

    test('aggregates player achievements and seals hidden-role awards on Story cards', () {
      final entries = [
        _entry(
          id: 'imp-1',
          gameId: GameId.impostor,
          headline: 'Crew closed the case!',
          highlight: 'Category: Weekend Spots · 4 anonymous votes.',
          awardTitle: 'Eagle-Eyed Crew',
          awardRecipients: const ['Alex', 'Sam', 'Kabir'],
        ),
        _entry(
          id: 'wt-1',
          gameId: GameId.whosThat,
          headline: '5 rounds · 20 secret votes',
          highlight: 'Main Character: Alex',
          rounds: 5,
          awardTitle: 'Main Character',
          awardRecipients: const ['Alex'],
        ),
        _entry(
          id: 'dr-1',
          gameId: GameId.dareRoulette,
          headline: '4 dares completed · 0 skipped',
          highlight: 'Category: Funny · 4 rounds played.',
          rounds: 4,
          awardTitle: 'Dare MVP',
          awardRecipients: const ['Riya'],
        ),
      ];
      final analytics = NightRecapAnalytics.fromEntries(entries);
      expect(analytics.totalGames, 3);
      expect(analytics.totalRounds, 10);
      expect(analytics.wrappedHeadline, 'Full lab rotation.');
      expect(analytics.achievements.first.nickname, 'Alex');
      expect(analytics.achievements.first.awardCount, 2);
      expect(isHiddenRoleAward(GameId.impostor, 'Eagle-Eyed Crew'), isTrue);
      expect(isHiddenRoleAward(GameId.impostor, 'Best Poker Face'), isTrue);
      expect(isHiddenRoleAward(GameId.whosThat, 'Main Character'), isFalse);
      expect(analytics.storySafeAwards.map((a) => a.title), [
        'Main Character',
        'Dare MVP',
      ]);
    });
  });

  testWidgets(
    'NightRecapScreen filters memories and opens spoiler-free 9:16 Story studio on 360x640',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final recap = NightRecapController();
      recap.recordEntry(
        _entry(
          id: 'dr-1',
          gameId: GameId.dareRoulette,
          rounds: 4,
          headline: '4 dares completed · 0 skipped',
          highlight: 'Category: Funny · 4 rounds played.',
          awardTitle: 'Dare MVP',
          awardRecipients: const ['Riya'],
        ),
      );
      recap.recordEntry(
        _entry(
          id: 'imp-1',
          gameId: GameId.impostor,
          headline: 'Crew caught Riya!',
          highlight: 'Secret word: Flea Market (Weekend Spots).',
          awardTitle: 'Best Poker Face',
          awardRecipients: const ['Riya'],
        ),
      );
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

      // Legacy secret word is redacted even on the main recap screen.
      expect(find.textContaining('Flea Market'), findsNothing);
      expect(find.text('PLAYER ACHIEVEMENTS'), findsOneWidget);
      expect(find.text('GAME AWARDS'), findsOneWidget);

      // Filter down to Dare Roulette only.
      await tester.scrollUntilVisible(
        find.byKey(const Key('recap-filter-dareRoulette')),
        180,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('night-recap-scroll-view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(
        find.byKey(const Key('recap-filter-dareRoulette')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('recap-filter-dareRoulette')));
      await tester.pumpAndSettle();
      expect(find.text('1 LOGGED'), findsOneWidget);

      // Open 9:16 portrait Story share card studio.
      await tester.tap(find.byKey(const Key('dock-story-card-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('night-story-share-card')), findsOneWidget);
      expect(find.textContaining('Flea Market'), findsNothing);
      expect(find.text('Crew closed the case!'), findsOneWidget);
      expect(find.text('Role sealed'), findsOneWidget);

      // Switch themes and copy spoiler-safe text.
      await tester.tap(find.byKey(const Key('story-theme-afterpartyCoral')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('story-copy-text-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('story-export-status')), findsOneWidget);

      // Enter and exit Clean View.
      await tester.tap(find.byKey(const Key('story-clean-view-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Clean View'), findsOneWidget);
      await tester.tapAt(const Offset(180, 320));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('close-story-card-button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SettingsScreen updates Night Recap count live and shows Reduced motion state',
    (tester) async {
      final recap = NightRecapController();
      recap.recordEntry(
        _entry(
          id: 'wt-1',
          gameId: GameId.whosThat,
          rounds: 5,
          headline: '5 rounds',
          highlight: 'Main Character: Alex',
        ),
      );
      final feedback = AppFeedbackController(enablePlatformAudio: false);
      addTearDown(() {
        recap.dispose();
        feedback.dispose();
      });

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: AppFeedbackScope(
            controller: feedback,
            child: NightRecapScope(
              controller: recap,
              child: MaterialApp(
                theme: AppTheme.dark(),
                home: const SettingsScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 game saved locally on this phone.'), findsOneWidget);
      expect(find.text('ON'), findsOneWidget);

      await recap.clearAll();
      await tester.pumpAndSettle();
      expect(
        find.text('Saved preferences stay on-device. No games logged yet.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ImpostorScreen plays game-complete fanfare and logs spoiler-free recap entry',
    (tester) async {
      tester.view.physicalSize = const Size(412, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final playedSounds = <String>[];
      final session = PartySessionController();
      for (final name in ['Alex', 'Riya', 'Sam']) {
        session.addPlayer(name);
      }
      final recap = NightRecapController();
      final feedback = AppFeedbackController(
        enablePlatformAudio: false,
        onSoundPlayed: (asset, _) => playedSounds.add(asset),
      );
      addTearDown(() {
        session.dispose();
        recap.dispose();
        feedback.dispose();
      });

      final repo = GameDeckRepository();
      await tester.runAsync(repo.loadImpostorPacks);

      await tester.pumpWidget(
        AppFeedbackScope(
          controller: feedback,
          child: NightRecapScope(
            controller: recap,
            child: PartySessionScope(
              controller: session,
              child: MaterialApp(
                theme: AppTheme.dark(),
                home: ImpostorScreen(repository: repo, random: Random(10)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      String? secretWord;
      for (final name in ['Alex', 'Riya', 'Sam']) {
        await tester.tap(find.text("I'm $name — tap to reveal"));
        await tester.pumpAndSettle();
        final wordFinder = find.byKey(const Key('secret-word-text'));
        if (wordFinder.evaluate().isNotEmpty) {
          secretWord = tester.widget<Text>(wordFinder).data!;
        }
        await tester.tap(find.byKey(const Key('hide-role-button')));
        await tester.pumpAndSettle();
      }

      // Force a 3-way split vote so the round finishes cleanly into roundResult.
      await tester.tap(find.byKey(const Key('ready-to-vote-button')));
      await tester.pumpAndSettle();
      const targets = ['player-2', 'player-3', 'player-1'];
      const names = ['Alex', 'Riya', 'Sam'];
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text("I'm ${names[i]} — tap to reveal"));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('suspect-option-${targets[i]}')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('lock-suspect-button')));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(const Key('reveal-verdict-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('unmask-impostor-button')));
      await tester.pumpAndSettle();

      expect(playedSounds, contains(AppAssets.soundFanfareWin));
      expect(recap.totalGamesPlayed, 1);
      final saved = recap.entries.first;
      expect(saved.highlight, isNot(contains(secretWord!)));
      expect(saved.headline, isNot(contains(secretWord)));
    },
  );

  testWidgets(
    'CountdownTimerCard fires final-5-second ticks only when sound is enabled',
    (tester) async {
      var fakeTime = DateTime(2026, 12, 10, 22, 0);
      final sounds = <String>[];
      final feedback = AppFeedbackController(
        enablePlatformAudio: false,
        onSoundPlayed: (asset, _) => sounds.add(asset),
        clock: () {
          fakeTime = fakeTime.add(const Duration(seconds: 1));
          return fakeTime;
        },
      );
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        AppFeedbackScope(
          controller: feedback,
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const Scaffold(
              body: CountdownTimerCard(
                durationSeconds: 3,
                toggleKey: Key('t-toggle'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('t-toggle')));
      await tester.pump(const Duration(seconds: 3));
      expect(sounds.where((s) => s == AppAssets.soundSpinTick).length, 2);
      expect(sounds, contains(AppAssets.soundTimerBuzzer));
    },
  );
}
