import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/prompts.dart';
import '../../../lobby/widgets/mood_option_card.dart';

/// Collectible perforated neon fate-ticket dare reveal
/// (`"YOUR FATE HAS BEEN SEALED."`).
class DareRevealView extends StatelessWidget {
  const DareRevealView({
    super.key,
    required this.player,
    required this.dare,
    required this.canReroll,
  });

  final Player player;
  final DarePrompt dare;
  final bool canReroll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = dare.category.accent;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final serialCode =
        'NO. ${(dare.id.codeUnits.fold<int>(17, (a, b) => a * 31 + b) % 89 + 10)}';

    return TweenAnimationBuilder<double>(
      key: ValueKey('reveal-${dare.id}'),
      tween: Tween(begin: reducedMotion ? 1.0 : 0.92, end: 1.0),
      duration: AppMotion.effectiveDuration(context, AppMotion.reveal),
      curve: AppMotion.revealCurve,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ArcadeSurface(
            accentColor: AppColors.lime,
            borderWidth: 1.5,
            showBottomLedge: false,
            gradientColors: const [
              Color(0xFF391852),
              Color(0xFF211036),
              Color(0xFF150A24),
            ],
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2.2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.lime, width: 1.8),
                  ),
                  child: PlayerAvatar(
                    nickname: player.nickname,
                    avatarIndex: player.avatarIndex,
                    size: 50,
                    highlighted: true,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'YOUR FATE HAS BEEN SEALED.',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.lime,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "${player.nickname}'s challenge",
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: AppColors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md + 4),

          // Perforated VIP fate ticket with scalloped die-cut side notches and
          // path-accurate drop shadow so punched semicircles stay transparent.
          CustomPaint(
            painter: _PerforatedTicketShadowPainter(
              notchRadius: 13,
              radius: 26,
              stubHeight: 90,
              accent: accent,
            ),
            child: ClipPath(
              clipper: const _PerforatedTicketClipper(
                notchRadius: 13,
                radius: 26,
                stubHeight: 90,
              ),
              child: CustomPaint(
                foregroundPainter: _PerforatedTicketBorderPainter(
                  notchRadius: 13,
                  radius: 26,
                  stubHeight: 90,
                  accent: accent,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.alphaBlend(
                          accent.withValues(alpha: 0.24),
                          const Color(0xFF241139),
                        ),
                        const Color(0xFF1F1033),
                        const Color(0xFF12081F),
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Gilded chromatic foil top bar.
                      Container(
                        height: 7,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFFF3DAA2),
                              accent,
                              AppColors.flaskMagenta,
                              AppColors.lime,
                            ],
                          ),
                        ),
                      ),
                      Stack(
                        children: [
                          // Overhead backstage flare behind the dare prompt.
                          Positioned.fill(
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: const Alignment(0.0, -0.35),
                                    radius: 0.95,
                                    colors: [
                                      accent.withValues(alpha: 0.20),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Subtle large editorial opening quote watermark.
                          Positioned(
                            top: 56,
                            left: 14,
                            child: IgnorePointer(
                              child: Transform.flip(
                                flipX: true,
                                child: Icon(
                                  Icons.format_quote_rounded,
                                  size: 62,
                                  color: const Color(0xFFE9C982)
                                      .withValues(alpha: 0.11),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg + 2,
                              AppSpacing.lg,
                              AppSpacing.lg + 2,
                              AppSpacing.xl + 4,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Wrap(
                                        spacing: AppSpacing.sm,
                                        runSpacing: AppSpacing.xs,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          StickerStamp(
                                            label: dare.category.label
                                                .toUpperCase(),
                                            backgroundColor: accent,
                                            icon: dare.category.icon,
                                          ),
                                          if (dare.hasTimer)
                                            Container(
                                              key: const Key(
                                                'dare-duration-badge',
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal:
                                                        AppSpacing.sm + 3,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.obsidian
                                                    .withValues(alpha: 0.88),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppRadius.pill,
                                                    ),
                                                border: Border.all(
                                                  color: AppColors.lime
                                                      .withValues(alpha: 0.78),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.timer_rounded,
                                                    size: 14,
                                                    color: AppColors.lime,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    '${dare.durationSeconds}s timed',
                                                    style: theme
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                          color: AppColors.lime,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontSize: 12,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      serialCode,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: const Color(0xFFE9C982)
                                                .withValues(alpha: 0.68),
                                            fontSize: 10.2,
                                            letterSpacing: 1.4,
                                            fontFeatures:
                                                AppTextStyles.tabularFigures,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xl + 4),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 112,
                                  ),
                                  child: Center(
                                    child: Text(
                                      dare.text,
                                      key: const Key('revealed-dare-text'),
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.headlineMedium
                                          ?.copyWith(
                                            color: AppColors.white,
                                            height: 1.24,
                                            fontSize: 25.5,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // Perforated ticket stub footer housing reroll token status.
                      Container(
                        height: 90,
                        color: const Color(0x880B0514),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg + 4,
                          vertical: AppSpacing.sm + 4,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _TicketTokenPill(
                                  icon: canReroll
                                      ? Icons.refresh_rounded
                                      : Icons.lock_clock_rounded,
                                  label: canReroll
                                      ? '1 REROLL LEFT'
                                      : 'REROLL USED',
                                  active: canReroll,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                const _TicketTokenPill(
                                  icon: Icons.shield_outlined,
                                  label: 'FREE TO SKIP',
                                  active: false,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              canReroll
                                  ? 'Accept it, burn your 1 reroll, or skip with zero drama.'
                                  : 'Reroll used for this turn. Accept it or skip with zero drama.',
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontSize: 11.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketTokenPill extends StatelessWidget {
  const _TicketTokenPill({
    required this.icon,
    required this.label,
    required this.active,
  });

  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final tint = active
        ? const Color(0xFFF3DAA2)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: active
              ? const Color(0x2EF3DAA2)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: active
                ? const Color(0x99F3DAA2)
                : Colors.white.withValues(alpha: 0.14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: tint),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: tint, fontSize: 9.2, letterSpacing: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Path _buildTicketPath(
  Size size, {
  required double radius,
  required double notchRadius,
  required double stubHeight,
}) {
  final notchY = (size.height - stubHeight).clamp(
    radius + notchRadius + 4,
    size.height - radius - notchRadius - 4,
  );
  return Path()
    ..moveTo(radius, 0)
    ..lineTo(size.width - radius, 0)
    ..quadraticBezierTo(size.width, 0, size.width, radius)
    ..lineTo(size.width, notchY - notchRadius)
    ..arcToPoint(
      Offset(size.width, notchY + notchRadius),
      radius: Radius.circular(notchRadius),
      clockwise: false,
    )
    ..lineTo(size.width, size.height - radius)
    ..quadraticBezierTo(
      size.width,
      size.height,
      size.width - radius,
      size.height,
    )
    ..lineTo(radius, size.height)
    ..quadraticBezierTo(0, size.height, 0, size.height - radius)
    ..lineTo(0, notchY + notchRadius)
    ..arcToPoint(
      Offset(0, notchY - notchRadius),
      radius: Radius.circular(notchRadius),
      clockwise: false,
    )
    ..lineTo(0, radius)
    ..quadraticBezierTo(0, 0, radius, 0)
    ..close();
}

class _PerforatedTicketClipper extends CustomClipper<Path> {
  const _PerforatedTicketClipper({
    required this.radius,
    required this.notchRadius,
    required this.stubHeight,
  });

  final double radius;
  final double notchRadius;
  final double stubHeight;

  @override
  Path getClip(Size size) => _buildTicketPath(
    size,
    radius: radius,
    notchRadius: notchRadius,
    stubHeight: stubHeight,
  );

  @override
  bool shouldReclip(covariant _PerforatedTicketClipper oldClipper) =>
      oldClipper.radius != radius ||
      oldClipper.notchRadius != notchRadius ||
      oldClipper.stubHeight != stubHeight;
}

class _PerforatedTicketBorderPainter extends CustomPainter {
  const _PerforatedTicketBorderPainter({
    required this.radius,
    required this.notchRadius,
    required this.stubHeight,
    required this.accent,
  });

  final double radius;
  final double notchRadius;
  final double stubHeight;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildTicketPath(
      size,
      radius: radius,
      notchRadius: notchRadius,
      stubHeight: stubHeight,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFF3DAA2),
            accent.withValues(alpha: 0.90),
            accent.withValues(alpha: 0.45),
            const Color(0x88E8C882),
          ],
        ).createShader(Offset.zero & size),
    );

    // Subtle dashed horizontal perforation crease connecting left/right notches.
    final y = size.height - stubHeight;
    final dashPaint = Paint()
      ..color = const Color(0x66F3DAA2)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    const dashW = 6.0;
    const gap = 6.0;
    for (
      var x = notchRadius + 8.0;
      x < size.width - notchRadius - 8;
      x += dashW + gap
    ) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + dashW).clamp(0.0, size.width - notchRadius - 8), y),
        dashPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PerforatedTicketBorderPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.stubHeight != stubHeight;
}

class _PerforatedTicketShadowPainter extends CustomPainter {
  const _PerforatedTicketShadowPainter({
    required this.radius,
    required this.notchRadius,
    required this.stubHeight,
    required this.accent,
  });

  final double radius;
  final double notchRadius;
  final double stubHeight;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildTicketPath(
      size,
      radius: radius,
      notchRadius: notchRadius,
      stubHeight: stubHeight,
    );
    // Paint drop shadow strictly outside the notched ticket contour.
    canvas.save();
    final outer = Path()
      ..addRect(Rect.fromLTWH(-60, -60, size.width + 120, size.height + 120));
    final cut = Path.combine(PathOperation.difference, outer, path);
    canvas.clipPath(cut);
    canvas.drawPath(
      path.shift(const Offset(0, 12)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.62)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = accent.withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PerforatedTicketShadowPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.stubHeight != stubHeight;
}
