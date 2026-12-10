import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/prompts.dart';
import '../../../lobby/widgets/mood_option_card.dart';
import 'room_vibe_bar.dart';
import 'studio_show_stage.dart';

/// Illuminated broadcast marquee billboard presenting each *Who's That?* prompt
/// with sweeping twin searchlights, perimeter stage bulbs, subtle entrance
/// perspective tilt, the seated panelist cast rail, and audience pulse buzzers.
class QuestionPresentationCard extends StatelessWidget {
  const QuestionPresentationCard({
    super.key,
    required this.prompt,
    required this.roundNumber,
    required this.onSkip,
    this.players = const [],
  });

  final WhosThatPrompt prompt;
  final int roundNumber;
  final VoidCallback onSkip;
  final List<Player> players;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = prompt.mood.accent;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      key: ValueKey('question-anim-${prompt.id}'),
      tween: Tween(begin: reducedMotion ? 1.0 : 0.0, end: 1.0),
      duration: AppMotion.effectiveDuration(
        context,
        const Duration(milliseconds: 520),
      ),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        final tilt = (1.0 - t) * 0.14;
        final scale = 0.93 + 0.07 * t;
        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0014)
          ..rotateX(tilt)
          ..scaleByDouble(scale, scale, 1.0, 1.0);
        return Opacity(
          opacity: (0.25 + 0.75 * t).clamp(0.0, 1.0),
          child: Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Read this out loud — everyone pick someone in your head.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.warmCream.withValues(alpha: 0.80),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 4),
                ArcadeSurface(
                  accentColor: studioGoldBright,
                  borderWidth: 2.2,
                  glowAlpha: 0.34,
                  radius: AppRadius.card + 8,
                  padding: EdgeInsets.zero,
                  gradientColors: const [
                    Color(0xFF3E2285),
                    Color(0xFF21114E),
                    Color(0xFF12082E),
                  ],
                  child: CustomPaint(
                    painter: StudioSpotlightsPainter(
                      leftBeamColor: accent,
                      rightBeamColor: AppColors.lime,
                      sweepProgress: t,
                      beamAlpha: 0.36,
                      showMarqueeBulbs: true,
                      bulbCountHorizontal: 10,
                      bulbCountVertical: 6,
                      showCornerBrackets: false,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg + 2,
                        AppSpacing.lg + 2,
                        AppSpacing.lg + 2,
                        AppSpacing.md + 4,
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Container(
                                  key: Key(
                                    'question-category-${prompt.mood.name}',
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        accent.withValues(alpha: 0.44),
                                        accent.withValues(alpha: 0.24),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                    border: Border.all(
                                      color: accent,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        prompt.mood.icon,
                                        size: 13,
                                        color: AppColors.white,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          prompt.mood.label.toUpperCase(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: AppColors.white,
                                                fontSize: 9.8,
                                                letterSpacing: 0.9,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.obsidian.withValues(
                                    alpha: 0.65,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: Border.all(
                                    color: studioGoldBright.withValues(
                                      alpha: 0.55,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'PROMPT Q$roundNumber',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: studioGoldBright,
                                    fontSize: 9.8,
                                    letterSpacing: 1.0,
                                    fontFeatures: AppTextStyles.tabularFigures,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg + 2),
                          Transform.scale(
                            scale:
                                0.88 + 0.12 * Curves.easeOutBack.transform(t),
                            child: const StickerStamp(
                              label: "WHO'S MOST LIKELY TO...",
                              backgroundColor: AppColors.lime,
                              angle: -0.022,
                              fontSize: 10.6,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md + 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 112),
                            child: Center(
                              child: Text(
                                prompt.text,
                                key: const Key('whos-that-question-text'),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: AppColors.white,
                                  fontSize: 25.5,
                                  height: 1.24,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0xB3090514),
                                      offset: Offset(0, 3),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md + 2),
                          Divider(
                            color: studioGoldBright.withValues(alpha: 0.22),
                            height: 1,
                          ),
                          const SizedBox(height: AppSpacing.sm + 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Swap freely before voting',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontSize: 11.4,
                                  ),
                                ),
                              ),
                              TactilePress(
                                child: TextButton.icon(
                                  key: const Key('skip-prompt-button'),
                                  onPressed: onSkip,
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.warmCream,
                                    backgroundColor: AppColors.obsidian
                                        .withValues(alpha: 0.56),
                                    side: BorderSide(
                                      color: Colors.white.withValues(
                                        alpha: 0.22,
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    minimumSize: const Size(0, 36),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.pill,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.shuffle_rounded,
                                    size: 15,
                                    color: studioGoldBright,
                                  ),
                                  label: const Text('Skip prompt'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                ?child,
              ],
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (players.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            StudioCastRail(players: players),
          ],
          const SizedBox(height: AppSpacing.md),
          RoomVibeBar(promptId: prompt.id),
        ],
      ),
    );
  }
}
