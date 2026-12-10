import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../assets/app_assets.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_motion.dart';

/// Named atmospheric lighting rigs powering LAFDA LAB's distinct zones.
enum StageTheme {
  /// Neon house-party entry hub with Purple, Flask Magenta & Coral bloom.
  hub,

  /// Warm crimson-magenta club spin pit for *Dare Roulette*.
  darePit,

  /// Criss-crossing Electric Purple & Neon Lime TV game-show beams for *Who's That?*.
  studioShow,

  /// Obsidian noir briefing room with radar rings & Coral security lasers for *The Impostor*.
  impostorLab,

  /// Celebratory neon violet-magenta-lime poster vault for *Night Recap*.
  recapVault,
}

/// Full-bleed cinematic backdrop layering each zone's optimised vertical WebP
/// stage artwork beneath a readability scrim and lightweight GPU lighting rig
/// (radial neon glows, dot-halftone corners, spotlight beams, or radar rings).
///
/// Falls back seamlessly to the procedural gradient + lighting rig if a bitmap
/// cannot be decoded.
class StageBackdrop extends StatelessWidget {
  const StageBackdrop({
    super.key,
    required this.child,
    this.stage = StageTheme.hub,
    this.accentOverride,
    this.secondaryOverride,
  });

  final Widget child;
  final StageTheme stage;
  final Color? accentOverride;
  final Color? secondaryOverride;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!isDark) return child;

    final palette = _StagePalette.fromStage(
      stage,
      accentOverride: accentOverride,
      secondaryOverride: secondaryOverride,
    );
    final duration = AppMotion.effectiveDuration(
      context,
      AppMotion.stageCrossfade,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: duration,
          curve: AppMotion.standardCurve,
          decoration: BoxDecoration(
            gradient: AppGradients.stageBase(
              top: palette.topBg,
              mid: palette.midBg,
              bottom: palette.bottomBg,
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: Opacity(
                opacity: palette.artworkOpacity,
                child: Image.asset(
                  palette.backgroundAsset,
                  key: ValueKey(palette.backgroundAsset),
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppGradients.stageReadabilityScrim(palette.midBg),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _StageAtmospherePainter(
                  stage: stage,
                  primaryGlow: palette.primaryGlow,
                  secondaryGlow: palette.secondaryGlow,
                  tertiaryGlow: palette.tertiaryGlow,
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _StagePalette {
  const _StagePalette({
    required this.topBg,
    required this.midBg,
    required this.bottomBg,
    required this.primaryGlow,
    required this.secondaryGlow,
    required this.tertiaryGlow,
    required this.backgroundAsset,
    required this.artworkOpacity,
  });

  final Color topBg;
  final Color midBg;
  final Color bottomBg;
  final Color primaryGlow;
  final Color secondaryGlow;
  final Color tertiaryGlow;
  final String backgroundAsset;
  final double artworkOpacity;

  factory _StagePalette.fromStage(
    StageTheme stage, {
    Color? accentOverride,
    Color? secondaryOverride,
  }) {
    final base = switch (stage) {
      StageTheme.hub => const _StagePalette(
        topBg: Color(0xFF1A0E31),
        midBg: AppColors.obsidian,
        bottomBg: Color(0xFF130B22),
        primaryGlow: AppColors.flaskMagenta,
        secondaryGlow: AppColors.electricPurple,
        tertiaryGlow: AppColors.coral,
        backgroundAsset: AppAssets.bgHub,
        artworkOpacity: 0.72,
      ),
      StageTheme.darePit => const _StagePalette(
        topBg: Color(0xFF280C26),
        midBg: Color(0xFF13081B),
        bottomBg: Color(0xFF1A0A22),
        primaryGlow: AppColors.coral,
        secondaryGlow: AppColors.flaskMagenta,
        tertiaryGlow: AppColors.lime,
        backgroundAsset: AppAssets.bgDarePit,
        artworkOpacity: 0.68,
      ),
      StageTheme.studioShow => const _StagePalette(
        topBg: Color(0xFF1C1044),
        midBg: Color(0xFF0F0A22),
        bottomBg: Color(0xFF170E33),
        primaryGlow: AppColors.electricPurple,
        secondaryGlow: AppColors.lime,
        tertiaryGlow: AppColors.flaskMagenta,
        backgroundAsset: AppAssets.bgStudioShow,
        artworkOpacity: 0.64,
      ),
      StageTheme.impostorLab => const _StagePalette(
        topBg: Color(0xFF101024),
        midBg: Color(0xFF080A13),
        bottomBg: Color(0xFF110C1E),
        primaryGlow: AppColors.coral,
        secondaryGlow: AppColors.arcadeMint,
        tertiaryGlow: AppColors.lime,
        backgroundAsset: AppAssets.bgImpostorLab,
        artworkOpacity: 0.62,
      ),
      StageTheme.recapVault => const _StagePalette(
        topBg: Color(0xFF231144),
        midBg: AppColors.obsidian,
        bottomBg: Color(0xFF1A0D2B),
        primaryGlow: AppColors.flaskMagenta,
        secondaryGlow: AppColors.lime,
        tertiaryGlow: AppColors.coral,
        backgroundAsset: AppAssets.bgHub,
        artworkOpacity: 0.56,
      ),
    };
    return _StagePalette(
      topBg: base.topBg,
      midBg: base.midBg,
      bottomBg: base.bottomBg,
      primaryGlow: accentOverride ?? base.primaryGlow,
      secondaryGlow: secondaryOverride ?? base.secondaryGlow,
      tertiaryGlow: base.tertiaryGlow,
      backgroundAsset: base.backgroundAsset,
      artworkOpacity: base.artworkOpacity,
    );
  }
}

class _StageAtmospherePainter extends CustomPainter {
  const _StageAtmospherePainter({
    required this.stage,
    required this.primaryGlow,
    required this.secondaryGlow,
    required this.tertiaryGlow,
  });

  final StageTheme stage;
  final Color primaryGlow;
  final Color secondaryGlow;
  final Color tertiaryGlow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    void drawOrb(Offset center, double radius, Color color, double alpha) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: alpha * 0.35),
              color.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.45, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    switch (stage) {
      case StageTheme.hub:
        drawOrb(Offset(w * 0.5, h * 0.12), w * 0.72, primaryGlow, 0.30);
        drawOrb(Offset(w * 0.92, h * 0.05), w * 0.52, tertiaryGlow, 0.24);
        drawOrb(Offset(w * 0.06, h * 0.42), w * 0.58, secondaryGlow, 0.24);
        drawOrb(Offset(w * 0.85, h * 0.82), w * 0.52, primaryGlow, 0.14);
        _paintHalftoneCorner(canvas, size, AppColors.warmCream, 0.055);
      case StageTheme.darePit:
        drawOrb(Offset(w * 0.5, h * 0.36), w * 0.78, secondaryGlow, 0.27);
        drawOrb(Offset(w * 0.88, h * 0.08), w * 0.56, primaryGlow, 0.28);
        drawOrb(Offset(w * 0.12, h * 0.78), w * 0.52, tertiaryGlow, 0.14);
        _paintRadialRays(
          canvas,
          Offset(w * 0.5, h * 0.36),
          math.max(w, h) * 0.75,
          primaryGlow.withValues(alpha: 0.045),
          count: 10,
        );
        _paintHalftoneCorner(canvas, size, AppColors.coral, 0.06);
      case StageTheme.studioShow:
        drawOrb(Offset(w * 0.5, h * 0.24), w * 0.76, primaryGlow, 0.30);
        drawOrb(Offset(w * 0.18, h * 0.02), w * 0.46, secondaryGlow, 0.20);
        drawOrb(Offset(w * 0.88, h * 0.72), w * 0.52, tertiaryGlow, 0.15);
        // Twin diagonal game-show volumetric spotlight cones.
        _paintBeam(
          canvas,
          origin: Offset(w * 0.08, -20),
          farA: Offset(w * 0.46, h * 0.76),
          farB: Offset(w * 0.92, h * 0.62),
          color: secondaryGlow.withValues(alpha: 0.11),
        );
        _paintBeam(
          canvas,
          origin: Offset(w * 0.92, -20),
          farA: Offset(w * 0.08, h * 0.62),
          farB: Offset(w * 0.54, h * 0.76),
          color: primaryGlow.withValues(alpha: 0.18),
        );
        _paintHalftoneCorner(canvas, size, AppColors.lime, 0.045);
      case StageTheme.impostorLab:
        drawOrb(Offset(w * 0.5, h * 0.18), w * 0.68, primaryGlow, 0.22);
        drawOrb(Offset(w * 0.84, h * 0.78), w * 0.58, secondaryGlow, 0.16);
        // Subtle radar sonar arcs.
        final radarCenter = Offset(w * 0.5, h * 0.32);
        final ringPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        for (var i = 1; i <= 4; i++) {
          ringPaint.color = secondaryGlow.withValues(alpha: 0.09 - i * 0.014);
          canvas.drawCircle(radarCenter, w * 0.22 * i, ringPaint);
        }
        // Thin diagonal security laser beams.
        canvas.drawLine(
          Offset(-20, h * 0.18),
          Offset(w + 20, h * 0.48),
          Paint()
            ..color = primaryGlow.withValues(alpha: 0.16)
            ..strokeWidth = 1.4,
        );
        canvas.drawLine(
          Offset(w + 20, h * 0.22),
          Offset(-20, h * 0.62),
          Paint()
            ..color = tertiaryGlow.withValues(alpha: 0.09)
            ..strokeWidth = 1.1,
        );
      case StageTheme.recapVault:
        drawOrb(Offset(w * 0.2, h * 0.12), w * 0.65, primaryGlow, 0.28);
        drawOrb(Offset(w * 0.86, h * 0.16), w * 0.56, secondaryGlow, 0.22);
        drawOrb(Offset(w * 0.5, h * 0.82), w * 0.62, tertiaryGlow, 0.16);
        _paintHalftoneCorner(canvas, size, AppColors.lime, 0.055);
    }
  }

  void _paintBeam(
    Canvas canvas, {
    required Offset origin,
    required Offset farA,
    required Offset farB,
    required Color color,
  }) {
    final path = Path()
      ..moveTo(origin.dx, origin.dy)
      ..lineTo(farA.dx, farA.dy)
      ..lineTo(farB.dx, farB.dy)
      ..close();
    final midFar = Offset((farA.dx + farB.dx) / 2, (farA.dy + farB.dy) / 2);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromPoints(origin, midFar)),
    );
  }

  void _paintRadialRays(
    Canvas canvas,
    Offset center,
    double radius,
    Color color, {
    required int count,
  }) {
    final step = (math.pi * 2) / count;
    final paint = Paint()..color = color;
    for (var i = 0; i < count; i++) {
      final start = i * step;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(
          Rect.fromCircle(center: center, radius: radius),
          start,
          step * 0.42,
          false,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  void _paintHalftoneCorner(
    Canvas canvas,
    Size size,
    Color color,
    double maxAlpha,
  ) {
    const gap = 16.0;
    final paint = Paint();
    final maxY = math.min(size.height * 0.34, 240.0);
    for (double y = 10; y < maxY; y += gap) {
      final fade = (1.0 - y / maxY).clamp(0.0, 1.0);
      paint.color = color.withValues(alpha: maxAlpha * fade);
      for (double x = 10; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 1.35 * fade + 0.45, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StageAtmospherePainter oldDelegate) =>
      oldDelegate.stage != stage ||
      oldDelegate.primaryGlow != primaryGlow ||
      oldDelegate.secondaryGlow != secondaryGlow ||
      oldDelegate.tertiaryGlow != tertiaryGlow;
}
