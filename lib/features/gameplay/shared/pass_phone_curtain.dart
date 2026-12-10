import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/arcade_button.dart';
import '../../../core/widgets/arcade_surface.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/sticker_stamp.dart';
import '../../../domain/models/player.dart';

/// Bold "eyes off" vault-style privacy curtain shown between turns in Pass the
/// Phone mode so secret votes and impostor roles stay hidden during handoff.
class PassPhoneCurtain extends StatelessWidget {
  const PassPhoneCurtain({
    super.key,
    required this.nextPlayer,
    required this.onReady,
    this.subtitle = 'Keep the screen tilted away from everyone else.',
    this.accentColor = AppColors.electricPurple,
    this.buttonTone = ArcadeTone.purple,
  });

  final Player nextPlayer;
  final VoidCallback onReady;
  final String subtitle;
  final Color accentColor;
  final ArcadeTone buttonTone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      key: ValueKey('curtain-${nextPlayer.id}'),
      tween: Tween(begin: reducedMotion ? 1.0 : 0.94, end: 1.0),
      duration: AppMotion.effectiveDuration(context, AppMotion.reveal),
      curve: AppMotion.revealCurve,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: ArcadeSurface(
        accentColor: accentColor,
        borderWidth: 2,
        glowAlpha: 0.28,
        radius: AppRadius.card + 6,
        gradientColors: [
          accentColor.withValues(alpha: 0.22),
          const Color(0xFF1A1130),
          AppColors.obsidian,
        ],
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg + 4,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const StickerStamp(
              label: 'EYES OFF · PRIVATE SCREEN',
              backgroundColor: AppColors.lime,
              icon: Icons.visibility_off_rounded,
              angle: -0.025,
            ),
            const SizedBox(height: AppSpacing.lg + 2),
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accentColor.withValues(alpha: 0.44),
                        accentColor.withValues(alpha: 0.0),
                      ],
                    ),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.42),
                      width: 1.5,
                    ),
                  ),
                ),
                PlayerAvatar(
                  nickname: nextPlayer.nickname,
                  avatarIndex: nextPlayer.avatarIndex,
                  size: 76,
                  highlighted: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md + 2),
            Text(
              'Pass the phone to ${nextPlayer.nickname}',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg + 4),
            ArcadeButton(
              label: "I'm ${nextPlayer.nickname} — tap to reveal",
              icon: Icons.lock_open_rounded,
              tone: buttonTone,
              onPressed: () {
                AppFeedbackScope.maybeRead(context)?.playCardFlip();
                onReady();
              },
            ),
          ],
        ),
      ),
    );
  }
}
