import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/app_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Original LAFDA LAB chemistry-flask brand mark paired with the centralised
/// product title in [AppConfig].
class PartyBrandMark extends StatelessWidget {
  const PartyBrandMark({
    super.key,
    this.iconSize = 36,
    this.showWordmark = true,
  });

  final double iconSize;
  final bool showWordmark;

  static const String logoAssetPath = 'assets/images/lafda_lab_logo.png';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(iconSize * 0.28);
    return Semantics(
      label: AppConfig.appName,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                color: AppColors.midnight,
                borderRadius: radius,
                border: Border.all(
                  color: AppColors.electricPurple.withValues(alpha: 0.65),
                  width: 1.35,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                logoAssetPath,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) =>
                    CustomPaint(painter: _FlaskEmblemPainter()),
              ),
            ),
          ),
          if (showWordmark) ...[
            const SizedBox(width: AppSpacing.sm + 2),
            Text(
              AppConfig.appName,
              style: theme.textTheme.titleLarge?.copyWith(
                letterSpacing: 0.4,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Custom vector chemistry flask filled with playful Electric Purple / Coral
/// potion and rising Neon Lime bubbles.
class _FlaskEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Flask silhouette (Erlenmeyer flask).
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

    // Glowing liquid fill clipped inside the lower flask chamber.
    canvas.save();
    canvas.clipPath(flaskPath);
    final liquidRect = Rect.fromLTWH(w * 0.15, h * 0.56, w * 0.70, h * 0.30);
    canvas.drawRect(
      liquidRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.electricPurple, AppColors.coral],
        ).createShader(liquidRect),
    );
    canvas.restore();

    // Crisp Warm Cream flask outline + lip rim.
    final outlinePaint = Paint()
      ..color = AppColors.warmCream
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, w * 0.055)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(flaskPath, outlinePaint);
    canvas.drawLine(
      Offset(w * 0.35, h * 0.22),
      Offset(w * 0.65, h * 0.22),
      outlinePaint,
    );

    // Rising Neon Lime chaos bubbles.
    final bubblePaint = Paint()..color = AppColors.lime;
    canvas.drawCircle(Offset(w * 0.44, h * 0.66), w * 0.055, bubblePaint);
    canvas.drawCircle(Offset(w * 0.58, h * 0.71), w * 0.04, bubblePaint);
    canvas.drawCircle(Offset(w * 0.53, h * 0.49), w * 0.045, bubblePaint);

    // Tiny spark escaping the flask neck.
    final cx = w * 0.68;
    final cy = h * 0.26;
    final spark = Path();
    for (var i = 0; i < 8; i++) {
      final r = i.isEven ? w * 0.10 : w * 0.032;
      final a = -math.pi / 2 + i * (math.pi / 4);
      final x = cx + r * math.cos(a);
      final y = cy + r * math.sin(a);
      if (i == 0) {
        spark.moveTo(x, y);
      } else {
        spark.lineTo(x, y);
      }
    }
    spark.close();
    canvas.drawPath(spark, bubblePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
