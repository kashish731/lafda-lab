import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/prompts.dart';
import '../../../lobby/widgets/mood_option_card.dart';
import '../../shared/countdown_timer_card.dart';

/// Active theatrical spotlight stage shown after a player accepts their dare.
///
/// Displays the shared [CountdownTimerCard] ONLY when [dare.hasTimer] is true.
class DareChallengeView extends StatelessWidget {
  const DareChallengeView({
    super.key,
    required this.player,
    required this.dare,
  });

  final Player player;
  final DarePrompt dare;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = dare.category.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArcadeSurface(
          accentColor: AppColors.lime,
          borderWidth: 1.7,
          glowAlpha: 0.24,
          gradientColors: const [
            Color(0xFF312A22),
            Color(0xFF231338),
            Color(0xFF150A24),
          ],
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2.4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.lime, width: 2.0),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.lime.withValues(alpha: 0.45),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: PlayerAvatar(
                  nickname: player.nickname,
                  avatarIndex: player.avatarIndex,
                  size: 52,
                  highlighted: true,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StickerStamp(
                      label: 'STAGE IS YOURS',
                      backgroundColor: AppColors.lime,
                      fontSize: 10,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${player.nickname} is up!',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.coral.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: AppColors.coral.withValues(alpha: 0.78),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6.5,
                      height: 6.5,
                      decoration: const BoxDecoration(
                        color: AppColors.coral,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'LIVE',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.warmCream,
                        fontSize: 9.8,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md + 2),

        // Overhead theatrical spotlight framing the live performance dare.
        ArcadeSurface(
          accentColor: accent,
          borderWidth: 2.0,
          glowAlpha: 0.28,
          radius: AppRadius.card + 8,
          padding: EdgeInsets.zero,
          gradientColors: [
            Color.alphaBlend(
              accent.withValues(alpha: 0.18),
              const Color(0xFF28143F),
            ),
            const Color(0xFF190C2B),
            const Color(0xFF11071E),
          ],
          child: CustomPaint(
            painter: _StageSpotlightPainter(accent: accent),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg + 2,
                AppSpacing.lg,
                AppSpacing.lg + 2,
                AppSpacing.xl,
              ),
              child: Column(
                children: [
                  // Overhead lamp pill fixture.
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.lime.withValues(alpha: 0.85),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.obsidian.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: accent.withValues(alpha: 0.72)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          dare.category.icon,
                          size: 13,
                          color: AppColors.warmCream,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          dare.category.label.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.warmCream,
                            fontSize: 10,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 96),
                    child: Center(
                      child: Text(
                        dare.text,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: AppColors.white,
                          height: 1.26,
                          fontSize: 25,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'All eyes on ${player.nickname} — tap done once the crowd sees it.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.warmCream.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (dare.hasTimer) ...[
          const SizedBox(height: AppSpacing.md + 2),
          CountdownTimerCard(
            key: ValueKey('challenge-timer-${dare.id}'),
            cardKey: const Key('challenge-timer-panel'),
            durationSeconds: dare.durationSeconds!,
            valueKey: const Key('challenge-timer-value'),
            toggleKey: const Key('challenge-timer-toggle'),
            resetKey: const Key('challenge-timer-reset'),
          ),
        ],
      ],
    );
  }
}

class _StageSpotlightPainter extends CustomPainter {
  const _StageSpotlightPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final beam = Path()
      ..moveTo(cx - 24, 18)
      ..lineTo(cx + 24, 18)
      ..lineTo(size.width * 0.94, size.height)
      ..lineTo(size.width * 0.06, size.height)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18)
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.lime.withValues(alpha: 0.28),
            accent.withValues(alpha: 0.13),
            const Color(0x0011071E),
          ],
          stops: const [0.0, 0.56, 1.0],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _StageSpotlightPainter oldDelegate) =>
      oldDelegate.accent != accent;
}
