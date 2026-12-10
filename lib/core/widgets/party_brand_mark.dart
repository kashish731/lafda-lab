import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_config.dart';
import '../assets/app_assets.dart';
import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// LAFDA LAB winking chemistry-flask mascot paired with the centralised bold
/// arcade wordmark from [AppConfig.appName].
///
/// Uses the cropped text-free [mascotAssetPath] at small sizes instead of
/// shrinking the full lockup so there is never illegible duplicated lettering.
class PartyBrandMark extends StatelessWidget {
  const PartyBrandMark({
    super.key,
    this.iconSize = 40,
    this.showWordmark = true,
  });

  final double iconSize;
  final bool showWordmark;

  static const String logoAssetPath = AppAssets.legacyLogo;
  static const String mascotAssetPath = AppAssets.mascotFlask;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: AppConfig.appName,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: MascotFlaskImage(size: iconSize, showGlow: true),
          ),
          if (showWordmark) ...[
            const SizedBox(width: AppSpacing.sm),
            CustomPaint(
              painter: _CoralSwooshPainter(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  AppConfig.appName,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontFamily: AppTextStyles.displayFamily,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    fontVariations: const [FontVariation.weight(900)],
                    letterSpacing: 0.3,
                    shadows: AppShadows.displayTextDepth,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Renders the cropped transparent winking chemistry-flask mascot with an
/// optional neon magenta halo and crisp custom-painted vector fallback.
class MascotFlaskImage extends StatelessWidget {
  const MascotFlaskImage({
    super.key,
    required this.size,
    this.showGlow = false,
  });

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      PartyBrandMark.mascotAssetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _FlaskEmblemPainter()),
      ),
    );

    if (!showGlow) return image;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size * 0.84,
            height: size * 0.84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                AppShadows.neonGlow(
                  AppColors.flaskMagenta,
                  alpha: 0.42,
                  blur: size * 0.38,
                  spread: size * 0.04,
                  offset: Offset.zero,
                ),
              ],
            ),
          ),
          image,
        ],
      ),
    );
  }
}

/// Diagonal coral-to-magenta accent swipe painted beneath the brand wordmark
/// to echo the brush ribbon in `lafda_lab_logo.png` while preserving a single
/// accessible [Text] node for [AppConfig.appName].
class _CoralSwooshPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      size.width * 0.56,
      size.height * 0.14,
      size.width * 0.46,
      size.height * 0.78,
    );
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.rotate(-0.045);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: rect.width,
          height: rect.height,
        ),
        const Radius.circular(6),
      ),
      Paint()..shader = AppGradients.brandSwoosh.createShader(rect),
    );
    canvas.restore();

    // Crisp lime underline swoosh under the wordmark.
    final line = Path()
      ..moveTo(size.width * 0.06, size.height + 1.5)
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height - 2.2,
        size.width * 0.92,
        size.height + 0.5,
      );
    canvas.drawPath(
      line,
      Paint()
        ..color = AppColors.lime.withValues(alpha: 0.88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Custom vector chemistry flask fallback rendered if bitmap decoding fails.
class _FlaskEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final flaskPath = Path()
      ..moveTo(w * 0.40, h * 0.22)
      ..lineTo(w * 0.40, h * 0.41)
      ..lineTo(w * 0.20, h * 0.74)
      ..quadraticBezierTo(w * 0.17, h * 0.82, w * 0.26, h * 0.82)
      ..lineTo(w * 0.74, h * 0.82)
      ..quadraticBezierTo(w * 0.83, h * 0.82, w * 0.80, h * 0.74)
      ..lineTo(w * 0.60, h * 0.41)
      ..lineTo(w * 0.60, h * 0.22)
      ..close();

    canvas.save();
    canvas.clipPath(flaskPath);
    final liquidRect = Rect.fromLTWH(w * 0.15, h * 0.54, w * 0.70, h * 0.30);
    canvas.drawRect(
      liquidRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.flaskMagenta, AppColors.electricPurple],
        ).createShader(liquidRect),
    );
    canvas.restore();

    final outlinePaint = Paint()
      ..color = AppColors.warmCream
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, w * 0.055)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(flaskPath, outlinePaint);
    canvas.drawLine(
      Offset(w * 0.35, h * 0.22),
      Offset(w * 0.65, h * 0.22),
      outlinePaint,
    );

    final bubblePaint = Paint()..color = AppColors.lime;
    canvas.drawCircle(Offset(w * 0.44, h * 0.66), w * 0.055, bubblePaint);
    canvas.drawCircle(Offset(w * 0.58, h * 0.71), w * 0.04, bubblePaint);
    canvas.drawCircle(Offset(w * 0.52, h * 0.48), w * 0.045, bubblePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
