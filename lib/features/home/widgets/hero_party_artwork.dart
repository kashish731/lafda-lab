import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/party_brand_mark.dart';

/// Layered neon house-party centerpiece for the Home hero card.
///
/// Fans glossy holographic mini-tickets cropped from all three game posters
/// behind the winking LAFDA LAB chemistry-flask mascot, framed inside an
/// elliptical orbital spotlight ring with radial sunburst depth, translucent
/// floating chemistry bubbles, and a grounded neon floor bounce.
///
/// Plays a bounded arcade-bounce entrance transition and, when [ambientMotion]
/// is enabled and reduced-motion is off, loops a calm breathing/floating drift.
class HeroPartyArtwork extends StatefulWidget {
  const HeroPartyArtwork({
    super.key,
    this.height = 204,
    this.accentColor = AppColors.flaskMagenta,
    this.ambientMotion = true,
  });

  final double height;
  final Color accentColor;
  final bool ambientMotion;

  @override
  State<HeroPartyArtwork> createState() => _HeroPartyArtworkState();
}

class _HeroPartyArtworkState extends State<HeroPartyArtwork>
    with TickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: AppMotion.heroEntrance,
  );
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3800),
  );
  late final Listenable _combinedAnimation = Listenable.merge([
    _entrance,
    _ambient,
  ]);

  @override
  void initState() {
    super.initState();
    _entrance.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAmbientTicker();
  }

  @override
  void didUpdateWidget(covariant HeroPartyArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ambientMotion != widget.ambientMotion) {
      _syncAmbientTicker();
    }
  }

  void _syncAmbientTicker() {
    final shouldRun =
        widget.ambientMotion && !MediaQuery.disableAnimationsOf(context);
    if (shouldRun) {
      if (!_ambient.isAnimating) {
        _ambient.repeat();
      }
    } else if (_ambient.isAnimating) {
      _ambient.stop();
      _ambient.value = 0;
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final h = widget.height;

    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          height: h,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: _combinedAnimation,
            builder: (context, _) {
              final enter = reducedMotion
                  ? 1.0
                  : AppMotion.arcadeBounce
                        .transform(_entrance.value)
                        .clamp(0.0, 1.06);
              final phase = (widget.ambientMotion && !reducedMotion)
                  ? _ambient.value * math.pi * 2
                  : 0.0;
              final bob = math.sin(phase);
              final counterBob = math.cos(phase);
              final pulse = 0.5 + 0.5 * math.sin(phase);

              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Concentric neon spotlight, subtle sunburst wedges & orbit ring.
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _HeroPortalPainter(
                          accentColor: widget.accentColor,
                          pulse: pulse,
                          rotationOffset: phase * 0.08,
                        ),
                      ),
                    ),
                  ),

                  // Rear-left peeking Spy / Impostor holographic ticket.
                  Transform.translate(
                    offset: Offset(-64 * enter, -40 * enter + counterBob * 3.0),
                    child: Transform.rotate(
                      angle: -0.14 * enter + bob * 0.015,
                      child: _PosterFoilTicket(
                        width: 64,
                        height: 82,
                        assetPath: AppAssets.posterImpostor,
                        borderColor: AppColors.arcadeMint.withValues(
                          alpha: 0.85,
                        ),
                        glowColor: AppColors.arcadeMint,
                        fallbackColor: const Color(0xFF131D2D),
                        fallbackIcon: Icons.visibility_rounded,
                      ),
                    ),
                  ),

                  // Left primary tilted Dare Roulette bottle-spin foil ticket.
                  Transform.translate(
                    offset: Offset(-104 * enter, 14 + bob * -3.6),
                    child: Transform.rotate(
                      angle: -0.29 * enter - counterBob * 0.02,
                      child: _PosterFoilTicket(
                        width: 78,
                        height: 100,
                        assetPath: AppAssets.posterDareRoulette,
                        borderColor: AppColors.coral.withValues(alpha: 0.92),
                        glowColor: AppColors.coral,
                        fallbackColor: const Color(0xFF5D163A),
                        fallbackIcon: Icons.local_fire_department_rounded,
                      ),
                    ),
                  ),

                  // Right primary tilted Who's That? spotlight cards foil ticket.
                  Transform.translate(
                    offset: Offset(104 * enter, 10 + counterBob * -3.6),
                    child: Transform.rotate(
                      angle: 0.27 * enter + bob * 0.02,
                      child: _PosterFoilTicket(
                        width: 78,
                        height: 100,
                        assetPath: AppAssets.posterWhosThat,
                        borderColor: AppColors.lime.withValues(alpha: 0.92),
                        glowColor: AppColors.electricPurple,
                        fallbackColor: const Color(0xFF3E1F93),
                        fallbackIcon: Icons.question_mark_rounded,
                      ),
                    ),
                  ),

                  // Ambient diamond sparkle & neon pill accents flanking the crest.
                  Positioned(
                    top: 14 + counterBob * 3.5,
                    left: 28,
                    child: _SparkleDot(
                      size: 16,
                      color: AppColors.lime,
                      scale: 0.88 + 0.16 * pulse,
                    ),
                  ),
                  Positioned(
                    top: 18 - bob * 3.5,
                    right: 34,
                    child: _SparkleDot(
                      size: 18,
                      color: AppColors.arcadeMint,
                      scale: 1.04 - 0.16 * pulse,
                    ),
                  ),
                  Positioned(
                    bottom: 20 + bob * 2.5,
                    right: 26,
                    child: _GlowingBubble(size: 11, color: AppColors.coral),
                  ),
                  Positioned(
                    bottom: 28 - counterBob * 2.5,
                    left: 26,
                    child: _GlowingBubble(
                      size: 9,
                      color: AppColors.flaskMagenta,
                    ),
                  ),

                  // Soft glowing floor reflection directly beneath the flask.
                  Positioned(
                    bottom: 6,
                    child: Transform.scale(
                      scaleX: 1.0 - 0.05 * bob,
                      child: Container(
                        width: 136,
                        height: 20,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          gradient: RadialGradient(
                            colors: [
                              AppColors.flaskMagenta.withValues(alpha: 0.36),
                              AppColors.electricPurple.withValues(alpha: 0.16),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.52, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Center hero winking LAFDA LAB chemistry-flask mascot.
                  Transform.translate(
                    offset: Offset(0, -2 + bob * 4.5),
                    child: Transform.rotate(
                      angle: counterBob * 0.018,
                      child: Transform.scale(
                        scale: reducedMotion ? 1.0 : (0.76 + 0.24 * enter),
                        child: MascotFlaskImage(size: h * 0.90, showGlow: true),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PosterFoilTicket extends StatelessWidget {
  const _PosterFoilTicket({
    required this.width,
    required this.height,
    required this.assetPath,
    required this.borderColor,
    required this.glowColor,
    required this.fallbackColor,
    required this.fallbackIcon,
  });

  final double width;
  final double height;
  final String assetPath;
  final Color borderColor;
  final Color glowColor;
  final Color fallbackColor;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.button + 1);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: fallbackColor,
        border: Border.all(color: borderColor, width: 2.1),
        boxShadow: [
          const BoxShadow(
            color: Color(0xC8090612),
            offset: Offset(0, 6),
            blurRadius: 0,
          ),
          AppShadows.neonGlow(
            glowColor,
            alpha: 0.44,
            blur: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.button - 1),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              assetPath,
              fit: BoxFit.cover,
              alignment: const Alignment(0.72, 0.0),
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => Center(
                child: Icon(fallbackIcon, color: AppColors.warmCream, size: 28),
              ),
            ),
            // Diagonal glossy arcade-card foil sheen.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.26),
                    Colors.white.withValues(alpha: 0.0),
                    AppColors.obsidian.withValues(alpha: 0.22),
                  ],
                  stops: const [0.0, 0.44, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroPortalPainter extends CustomPainter {
  const _HeroPortalPainter({
    required this.accentColor,
    required this.pulse,
    required this.rotationOffset,
  });

  final Color accentColor;
  final double pulse;
  final double rotationOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.50);
    final maxR = math.min(size.width * 0.48, size.height * 0.78);

    // Multi-layered radial neon spotlight halo reacting subtly to pulse & mood.
    final haloRect = Rect.fromCircle(center: center, radius: maxR * 1.18);
    canvas.drawCircle(
      center,
      maxR * 1.18,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accentColor.withValues(alpha: 0.34 + 0.08 * pulse),
            AppColors.electricPurple.withValues(alpha: 0.22 + 0.05 * pulse),
            AppColors.coral.withValues(alpha: 0.08),
            Colors.transparent,
          ],
          stops: const [0.0, 0.38, 0.68, 1.0],
        ).createShader(haloRect),
    );

    // Soft comic-arcade radial sunburst wedges.
    const rayCount = 12;
    final step = (math.pi * 2) / rayCount;
    final rayPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.warmCream.withValues(alpha: 0.09),
          AppColors.warmCream.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: maxR));
    for (var i = 0; i < rayCount; i++) {
      final start = i * step + rotationOffset;
      final ray = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(
          Rect.fromCircle(center: center, radius: maxR),
          start,
          step * 0.36,
          false,
        )
        ..close();
      canvas.drawPath(ray, rayPaint);
    }

    // Tilted luminous neon orbital ring passing dynamically behind the mascot.
    canvas.save();
    canvas.translate(center.dx, center.dy + 12);
    canvas.rotate(-0.18);
    final orbitRect = Rect.fromCenter(
      center: Offset.zero,
      width: math.min(size.width * 0.88, 326),
      height: size.height * 0.44,
    );
    canvas.drawOval(
      orbitRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AppColors.warmCream.withValues(alpha: 0.18),
    );
    canvas.drawArc(
      orbitRect,
      -0.4 + rotationOffset * 2,
      1.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = AppColors.lime.withValues(alpha: 0.68),
    );
    canvas.drawArc(
      orbitRect,
      math.pi - 0.5 + rotationOffset * 2,
      1.2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = AppColors.arcadeMint.withValues(alpha: 0.62),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeroPortalPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor ||
      oldDelegate.pulse != pulse ||
      oldDelegate.rotationOffset != rotationOffset;
}

class _SparkleDot extends StatelessWidget {
  const _SparkleDot({
    required this.size,
    required this.color,
    required this.scale,
  });

  final double size;
  final Color color;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: scale,
      child: Icon(
        Icons.auto_awesome_rounded,
        size: size,
        color: color,
        shadows: [Shadow(color: color.withValues(alpha: 0.72), blurRadius: 10)],
      ),
    );
  }
}

class _GlowingBubble extends StatelessWidget {
  const _GlowingBubble({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.26),
        border: Border.all(color: color.withValues(alpha: 0.9), width: 1.5),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 8),
        ],
      ),
    );
  }
}
