import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:party_games_app/core/assets/app_assets.dart';
import 'package:party_games_app/core/theme/app_colors.dart';
import 'package:party_games_app/core/theme/app_gradients.dart';
import 'package:party_games_app/core/theme/app_theme.dart';
import 'package:party_games_app/core/widgets/arcade_button.dart';
import 'package:party_games_app/core/widgets/arcade_surface.dart';
import 'package:party_games_app/core/widgets/player_avatar.dart';
import 'package:party_games_app/core/widgets/stage_backdrop.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppAssets & palette alignment', () {
    test(
      'all 8 avatar asset, colour, deep tone, icon, and label lists match',
      () {
        expect(AppAssets.playerAvatars, hasLength(8));
        expect(playerAvatarNames, hasLength(8));
        expect(playerAvatarIcons, hasLength(8));
        expect(AppColors.avatarPalette, hasLength(8));
        expect(AppGradients.avatarDeepTones, hasLength(8));
        expect(AppAssets.playerAvatars.toSet(), hasLength(8));
      },
    );

    test(
      'every registered runtime image exists in the Flutter asset bundle',
      () async {
        expect(AppAssets.allRuntimeImages, hasLength(20));
        for (final assetPath in AppAssets.allRuntimeImages) {
          final data = await rootBundle.load(assetPath);
          expect(
            data.lengthInBytes,
            greaterThan(0),
            reason: '$assetPath must be non-empty in rootBundle',
          );
          expect(
            data.lengthInBytes,
            lessThan(100 * 1024),
            reason: '$assetPath should remain Android-optimised (<100 KB)',
          );
        }
      },
    );

    test('every registered audio cue exists on disk', () {
      const sounds = [
        AppAssets.soundButtonTap,
        AppAssets.soundSelectPop,
        AppAssets.soundVoteLock,
        AppAssets.soundCardFlip,
        AppAssets.soundTimerBuzzer,
        AppAssets.soundSpinTick,
        AppAssets.soundRevealChime,
        AppAssets.soundFanfareWin,
      ];
      for (final relativePath in sounds) {
        final file = File('assets/$relativePath');
        expect(
          file.existsSync(),
          isTrue,
          reason: 'Missing assets/$relativePath',
        );
        expect(file.lengthSync(), greaterThan(0));
      }
    });
  });

  group('Core arcade design-system widgets', () {
    testWidgets('StageBackdrop renders all StageTheme presets cleanly', (
      tester,
    ) async {
      for (final stage in StageTheme.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: StageBackdrop(
                stage: stage,
                child: Center(child: Text(stage.name)),
              ),
            ),
          ),
        );
        expect(find.text(stage.name), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets(
      'ArcadeButton renders enabled and disabled states for all tones',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    for (final tone in ArcadeTone.values) ...[
                      ArcadeButton(
                        label: '${tone.name} on',
                        tone: tone,
                        onPressed: () => taps++,
                      ),
                      ArcadeButton(
                        label: '${tone.name} off',
                        tone: tone,
                        onPressed: null,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('lime on'));
        await tester.tap(find.text('lime off'), warnIfMissed: false);
        expect(taps, 1);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PlayerAvatar renders all 8 stickers, host crown, and initial fallback',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: Scaffold(
              body: ArcadeSurface(
                accentColor: AppColors.electricPurple,
                glowAlpha: 0.25,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < 8; i++)
                      PlayerAvatar(
                        nickname: playerAvatarNames[i],
                        avatarIndex: i,
                        size: 48,
                        isHost: i == 0,
                        highlighted: i == 2,
                      ),
                    const PlayerAvatar(
                      nickname: 'Zara',
                      avatarIndex: 1,
                      size: 40,
                      showIcon: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(find.text('Z'), findsOneWidget);
        expect(find.byType(PlayerAvatar), findsNWidgets(9));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
