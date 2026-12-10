import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/player.dart';
import 'noir_dossier_widgets.dart';

/// High-tension last-chance 2 × 3 coded intercept keypad shown when the room
/// catches The Impostor by strict vote plurality (1 secret word + 5 decoys,
/// single shot to steal the win).
class FinalGuessView extends StatelessWidget {
  const FinalGuessView({
    super.key,
    required this.impostor,
    required this.category,
    required this.wordChoices,
    required this.onGuess,
    required this.onSkipGuess,
  });

  final Player impostor;
  final String category;
  final List<String> wordChoices;
  final ValueChanged<String> onGuess;
  final VoidCallback onSkipGuess;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < wordChoices.length; i += 2) {
      final first = wordChoices[i];
      final second = i + 1 < wordChoices.length ? wordChoices[i + 1] : null;
      final firstCode = String.fromCharCode(65 + i);
      final secondCode = String.fromCharCode(66 + i);
      rows.add(
        Padding(
          padding: EdgeInsets.only(
            bottom: i + 2 < wordChoices.length ? AppSpacing.sm + 4 : 0,
          ),
          child: Row(
            children: [
              Expanded(
                child: _InterceptKeyTile(
                  code: firstCode,
                  word: first,
                  onTap: () => onGuess(first),
                ),
              ),
              const SizedBox(width: AppSpacing.sm + 4),
              if (second != null)
                Expanded(
                  child: _InterceptKeyTile(
                    code: secondCode,
                    word: second,
                    onTap: () => onGuess(second),
                  ),
                )
              else
                const Spacer(),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArcadeSurface(
          accentColor: AppColors.coral,
          borderWidth: 2.2,
          glowAlpha: 0.36,
          radius: AppRadius.card + 6,
          gradientColors: NoirPalette.crimsonCard,
          padding: EdgeInsets.zero,
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: NoirDossierBackdropPainter(
                      accentColor: AppColors.coral,
                      secondaryColor: AppColors.arcadeMint,
                      beamAlpha: 0.24,
                      reticleCenter: Alignment(0, -0.16),
                      reticleRadius: 56,
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const NoirHazardStripe(color: AppColors.coral, height: 8),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md + 4,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        const StickerStamp(
                          label: 'CAUGHT IN 4K.',
                          backgroundColor: AppColors.coral,
                          outlined: true,
                          icon: Icons.warning_amber_rounded,
                          angle: -0.032,
                        ),
                        const SizedBox(height: AppSpacing.md + 2),
                        Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.obsidian.withValues(
                                  alpha: 0.64,
                                ),
                                border: Border.all(
                                  color: AppColors.coral,
                                  width: 2.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.coral.withValues(
                                      alpha: 0.42,
                                    ),
                                    blurRadius: 24,
                                  ),
                                ],
                              ),
                              child: PlayerAvatar(
                                nickname: impostor.nickname,
                                avatarIndex: impostor.avatarIndex,
                                size: 68,
                                highlighted: true,
                              ),
                            ),
                            Positioned(
                              bottom: -7,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.coral,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(
                                    color: AppColors.obsidian,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  'EXPOSED',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.obsidian,
                                    fontSize: 8.4,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md + 6),
                        Text(
                          '${impostor.nickname.toUpperCase()} WAS THE IMPOSTOR.',
                          key: const Key('impostor-caught-headline'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs + 3),
                        Text(
                          'Last chance: pick the secret word in "$category" from '
                          'these ${wordChoices.length} tiles to steal the win.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: const Color(0xFFFFD4CB),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md + 4),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: AppSpacing.xs + 3,
          ),
          decoration: BoxDecoration(
            color: AppColors.obsidian.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(AppRadius.button - 2),
            border: Border.all(color: AppColors.lime.withValues(alpha: 0.40)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.key_rounded, size: 14, color: AppColors.lime),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'PICK THE SECRET WORD (1 SHOT)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.lime,
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w900,
                    fontSize: 10.2,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        ...rows,
        const SizedBox(height: AppSpacing.md - 2),
        Align(
          alignment: Alignment.center,
          child: TextButton.icon(
            key: const Key('skip-impostor-guess-button'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.mutedCream,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs + 3,
              ),
              backgroundColor: AppColors.obsidian.withValues(alpha: 0.56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                side: BorderSide(
                  color: AppColors.outlineDark.withValues(alpha: 0.85),
                ),
              ),
            ),
            onPressed: onSkipGuess,
            icon: const Icon(Icons.close_rounded, size: 15),
            label: const Text('Skip guess'),
          ),
        ),
      ],
    );
  }
}

class _InterceptKeyTile extends StatelessWidget {
  const _InterceptKeyTile({
    required this.code,
    required this.word,
    required this.onTap,
  });

  final String code;
  final String word;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.card - 1);

    return TactilePress(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Container(
          constraints: const BoxConstraints(minHeight: 82),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E2942), Color(0xFF111528)],
            ),
            border: Border.all(
              color: AppColors.arcadeMint.withValues(alpha: 0.76),
              width: 1.7,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0xFF070A14),
                offset: Offset(0, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card - 2.5),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: Key('word-guess-$word'),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 11),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.arcadeMint.withValues(
                                alpha: 0.16,
                              ),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: AppColors.arcadeMint.withValues(
                                  alpha: 0.55,
                                ),
                              ),
                            ),
                            child: Text(
                              'FILE $code',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.arcadeMint,
                                fontSize: 8.2,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.gps_fixed_rounded,
                            size: 13,
                            color: AppColors.lime,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        word,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.18,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
