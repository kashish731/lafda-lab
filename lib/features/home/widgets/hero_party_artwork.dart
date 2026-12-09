import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';

/// Original vector hero illustration for the Home landing card.
///
/// Depicts a stylized late-night tabletop ring with orbital player pips,
/// fanned party cards, and a central bottle silhouette. Uses a bounded
/// entrance animation so it feels alive without interfering with layout or tests.
class HeroPartyArtwork extends StatefulWidget {
  const HeroPartyArtwork({super.key, this.height = 148});

  final double height;

  @override
  State<HeroPartyArtwork> createState() => _HeroPartyArtworkState();
}

class _HeroPartyArtworkState extends State<HeroPartyArtwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.heroEntrance,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.button),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = reducedMotion
                  ? 1.0
                  : AppMotion.standardCurve.transform(_controller.value);
              return CustomPaint(painter: _HeroArtworkPainter(progress: t));
            },
          ),
        ),
      ),
    );
  }
}

class _HeroArtworkPainter extends CustomPainter {
  const _HeroArtworkPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = Offset(size.width * 0.5, size.height * 0.54);

    // Recessed midnight tabletop gradient.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B2042), Color(0xFF1A1429)],
        ).createShader(rect),
    );

    // Soft Electric Purple spotlight under the bottle ring.
    canvas.drawCircle(
      center,
      size.height * 0.62,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                AppColors.electricPurple.withValues(alpha: 0.28 * progress),
                AppColors.electricPurple.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(center: center, radius: size.height * 0.62),
            ),
    );

    // Dashed-feel concentric rings.
    final ringR = size.height * 0.37;
    canvas.drawCircle(
      center,
      ringR,
      Paint()
        ..color = AppColors.outlineBright.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );
    canvas.drawCircle(
      center,
      ringR * 1.48,
      Paint()
        ..color = AppColors.outlineDark.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // 6 player orbital pips around the tabletop ring.
    final pipColors = [
      AppColors.lime,
      AppColors.coral,
      AppColors.electricPurple,
      const Color(0xFF56D4C8),
      const Color(0xFFFFB85C),
      AppColors.warmCream,
    ];
    for (var i = 0; i < pipColors.length; i++) {
      final angle =
          -math.pi / 2 +
          (i * math.pi * 2 / pipColors.length) +
          (1 - progress) * 0.3;
      final p = Offset(
        center.dx + ringR * math.cos(angle),
        center.dy + ringR * math.sin(angle),
      );
      canvas.drawCircle(
        p,
        i == 0 ? 6.5 : 5,
        Paint()..color = pipColors[i].withValues(alpha: progress),
      );
    }

    // Left fanned prompt cards motif.
    canvas.save();
    canvas.translate(size.width * 0.17, size.height * 0.56);
    canvas.rotate(-0.24 * progress);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 38, height: 50),
        const Radius.circular(8),
      ),
      Paint()..color = AppColors.surfacePurpleBright.withValues(alpha: 0.85),
    );
    canvas.rotate(0.28 * progress);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(10, -4), width: 38, height: 50),
        const Radius.circular(8),
      ),
      Paint()..color = AppColors.electricPurple.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      const Offset(10, -10),
      4.5,
      Paint()..color = AppColors.lime,
    );
    canvas.restore();

    // Right sly mask/spark card motif.
    canvas.save();
    canvas.translate(size.width * 0.83, size.height * 0.5);
    canvas.rotate(0.18 * progress);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 42, height: 42),
        const Radius.circular(11),
      ),
      Paint()..color = AppColors.coral.withValues(alpha: 0.2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 42, height: 42),
        const Radius.circular(11),
      ),
      Paint()
        ..color = AppColors.coral.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    // Four-point spark inside right badge.
    final spark = Path();
    for (var i = 0; i < 8; i++) {
      final r = i.isEven ? 11.0 : 3.8;
      final a = -math.pi / 2 + i * (math.pi / 4);
      final pt = Offset(r * math.cos(a), r * math.sin(a));
      if (i == 0) {
        spark.moveTo(pt.dx, pt.dy);
      } else {
        spark.lineTo(pt.dx, pt.dy);
      }
    }
    spark.close();
    canvas.drawPath(spark, Paint()..color = AppColors.lime);
    canvas.restore();

    // Stylized centre bottle pointing to the top lime pip.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate((1 - progress) * -0.9 + 0.08);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, 7), width: 18, height: 30),
      const Radius.circular(7),
    );
    canvas.drawRRect(body, Paint()..color = AppColors.coral);
    final neck = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, -14), width: 8, height: 18),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(neck, Paint()..color = AppColors.warmCream);
    canvas.drawCircle(
      const Offset(0, -24),
      4.5,
      Paint()..color = AppColors.lime,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeroArtworkPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
