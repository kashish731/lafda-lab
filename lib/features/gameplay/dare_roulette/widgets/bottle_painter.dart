import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Draws a sleek stylized party bottle pointing straight UP (12 o'clock)
/// when rotation is `0` radians.
class PartyBottlePainter extends CustomPainter {
  const PartyBottlePainter({this.isSpinning = false, this.isLanded = false});

  final bool isSpinning;
  final bool isLanded;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final h = size.height;

    // Soft cast shadow underneath the bottle.
    final shadowPath = _bottleSilhouette(cx, h, offset: const Offset(0, 5));
    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    // Main glass body gradient (deep midnight-violet glass to electric purple sheen).
    final bodyPath = _bottleSilhouette(cx, h);
    final bodyRect = Rect.fromCenter(
      center: Offset(cx, h * 0.52),
      width: size.width * 0.6,
      height: h * 0.88,
    );
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF3E296E), Color(0xFF7B54E4), Color(0xFF2B1C4E)],
          stops: [0.0, 0.36, 1.0],
        ).createShader(bodyRect),
    );

    // Subtle glass rim outline.
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = AppColors.warmCream.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );

    // Stylish coral-orange waist label band.
    final labelRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, h * 0.64),
        width: size.width * 0.39,
        height: h * 0.21,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(
      labelRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.coral, Color(0xFFE35A42)],
        ).createShader(labelRect.outerRect),
    );

    // Minimal cream monogram stripe on the label.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, h * 0.64),
          width: size.width * 0.22,
          height: 3.5,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = AppColors.warmCream.withValues(alpha: 0.9),
    );

    // Specular glass reflection streak along the left contour.
    final shinePath = Path()
      ..moveTo(cx - size.width * 0.13, h * 0.44)
      ..quadraticBezierTo(
        cx - size.width * 0.17,
        h * 0.62,
        cx - size.width * 0.14,
        h * 0.82,
      );
    canvas.drawPath(
      shinePath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    // Neck collar ring.
    final collarRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, h * 0.23),
        width: size.width * 0.17,
        height: h * 0.055,
      ),
      const Radius.circular(3),
    );
    canvas.drawRRect(collarRect, Paint()..color = AppColors.warmCream);

    // High-visibility Neon Lime glowing pointer cap at 12 o'clock tip.
    if (isLanded || isSpinning) {
      canvas.drawCircle(
        Offset(cx, h * 0.1),
        size.width * 0.16,
        Paint()
          ..color = AppColors.lime.withValues(alpha: isLanded ? 0.42 : 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    final tipPath = Path()
      ..moveTo(cx, h * 0.03)
      ..lineTo(cx + size.width * 0.1, h * 0.17)
      ..lineTo(cx - size.width * 0.1, h * 0.17)
      ..close();
    canvas.drawPath(tipPath, Paint()..color = AppColors.lime);

    // Small centre pivot rivet so the bottle feels anchored to the tabletop.
    canvas.drawCircle(
      Offset(cx, h * 0.5),
      4.5,
      Paint()..color = AppColors.midnightDeep,
    );
    canvas.drawCircle(
      Offset(cx, h * 0.5),
      2.3,
      Paint()..color = AppColors.lime,
    );
  }

  Path _bottleSilhouette(double cx, double h, {Offset offset = Offset.zero}) {
    final dx = cx + offset.dx;
    final dy = offset.dy;
    final bodyHalfW = h * 0.17;
    final neckHalfW = h * 0.055;

    return Path()
      ..moveTo(dx - neckHalfW, dy + h * 0.15)
      ..lineTo(dx + neckHalfW, dy + h * 0.15)
      ..lineTo(dx + neckHalfW, dy + h * 0.31)
      ..cubicTo(
        dx + neckHalfW,
        dy + h * 0.39,
        dx + bodyHalfW,
        dy + h * 0.41,
        dx + bodyHalfW,
        dy + h * 0.49,
      )
      ..lineTo(dx + bodyHalfW, dy + h * 0.85)
      ..quadraticBezierTo(
        dx + bodyHalfW,
        dy + h * 0.92,
        dx + bodyHalfW * 0.55,
        dy + h * 0.92,
      )
      ..lineTo(dx - bodyHalfW * 0.55, dy + h * 0.92)
      ..quadraticBezierTo(
        dx - bodyHalfW,
        dy + h * 0.92,
        dx - bodyHalfW,
        dy + h * 0.85,
      )
      ..lineTo(dx - bodyHalfW, dy + h * 0.49)
      ..cubicTo(
        dx - bodyHalfW,
        dy + h * 0.41,
        dx - neckHalfW,
        dy + h * 0.39,
        dx - neckHalfW,
        dy + h * 0.31,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant PartyBottlePainter oldDelegate) =>
      oldDelegate.isSpinning != isSpinning || oldDelegate.isLanded != isLanded;
}
