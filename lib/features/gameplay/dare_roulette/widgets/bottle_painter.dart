import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Renders a studio-lit, translucent dark-emerald glass Truth-or-Dare bottle
/// pointing straight UP (12 o'clock / `-pi / 2` in canvas coordinates,
/// matching [BottleSpinMath.playerAngleForIndex]).
///
/// Key physical cues (pure Flutter [Canvas], zero external 3D dependencies):
/// - Slender brand-free long-neck silhouette with tapered neck, beveled crown
///   finish lip, molded locking transfer collar, lush rounded shoulders, heavy
///   curved heel, and concave recessed glass punt base.
/// - **World-space overhead lighting** driven by [bottleAngle]: the tabletop
///   contact shadow, softer elevated-neck shadow, refracted emerald caustic
///   pool, cylindrical glass density gradient, and overhead specular glints all
///   counter-rotate relative to the room light so reflections glide across the
///   curved glass naturally as the bottle spins.
/// - Thick molded side glass walls defined by dark total-internal-reflection
///   Fresnel bands and narrow inner emerald-jade catchlights instead of a flat
///   cartoon stroke outline.
/// - Delicate condensation beads across the chilled upper glass shoulder and a
///   curved, matte brand-free cream-parchment waist label with soft paper-vs-
///   glass gloss contrast.
/// - Velocity-scaled motion trail sweep arcs behind the neck tip when spinning.
class PartyBottlePainter extends CustomPainter {
  const PartyBottlePainter({
    this.isSpinning = false,
    this.isLanded = false,
    this.bottleAngle = 0.0,
    this.spinVelocity = 0.0,
    this.accentGlow = AppColors.coral,
  });

  final bool isSpinning;
  final bool isLanded;

  /// Current clockwise world rotation (radians) of the enclosing bottle widget,
  /// used to lock overhead key-light direction and cast shadows to the table.
  final double bottleAngle;

  /// Instantaneous normalized angular speed (`0..1`) driving subtle shadow
  /// separation and rotational glass streak trails.
  final double spinVelocity;

  /// Subtle ambient room bounce hue reflected along the far glass rim edge.
  final Color accentGlow;

  // Fixed overhead warm pendant key-light pointing down-right across the table.
  static const double _worldShadowAngle = 0.94; // ~54° clockwise from +X.

  static const List<(double xFactor, double yFactor, double radiusFactor)>
  _condensationDrops = [
    (-0.56, 0.435, 0.032),
    (-0.42, 0.482, 0.024),
    (-0.66, 0.512, 0.022),
    (0.36, 0.422, 0.028),
    (0.54, 0.468, 0.034),
    (0.45, 0.525, 0.020),
    (0.24, 0.495, 0.019),
    (-0.28, 0.372, 0.021),
    (0.29, 0.345, 0.018),
    (-0.54, 0.798, 0.029),
    (-0.32, 0.832, 0.021),
    (0.49, 0.808, 0.027),
    (0.30, 0.848, 0.022),
    (-0.62, 0.846, 0.019),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final cx = size.width / 2;

    // Slender, authentic long-neck beverage bottle proportions.
    final bw = math.min(size.width * 0.86, h * 0.295);
    final halfBody = bw * 0.50;
    final halfNeckTop = bw * 0.162;
    final halfNeckBase = bw * 0.196;
    final halfLip = bw * 0.214;
    final halfCollar = bw * 0.228;

    final topY = h * 0.028;
    final lipBottomY = h * 0.060;
    final collarTopY = h * 0.067;
    final collarBottomY = h * 0.094;
    final shoulderStartY = h * 0.325;
    final bodyStartY = h * 0.488;
    final heelStartY = h * 0.876;
    final bottomY = h * 0.958;

    final speed = isSpinning ? spinVelocity.clamp(0.0, 1.0) : 0.0;

    // Transform the fixed world shadow/light direction into bottle-local space.
    final localShadowAngle = _worldShadowAngle - bottleAngle;
    final shadowDir = Offset(
      math.cos(localShadowAngle),
      math.sin(localShadowAngle),
    );
    // Lateral component in [-1, 1] indicating which cylindrical flank faces the
    // warm overhead pendant light (`-1` = left side lit, `+1` = right side lit).
    final lightSide = (-shadowDir.dx).clamp(-1.0, 1.0);
    final lightShift = lightSide * 0.19;

    final bottlePath = _buildBottlePath(
      cx: cx,
      halfBody: halfBody,
      halfNeckTop: halfNeckTop,
      halfNeckBase: halfNeckBase,
      halfLip: halfLip,
      halfCollar: halfCollar,
      topY: topY,
      lipBottomY: lipBottomY,
      collarTopY: collarTopY,
      collarBottomY: collarBottomY,
      shoulderStartY: shoulderStartY,
      bodyStartY: bodyStartY,
      heelStartY: heelStartY,
      bottomY: bottomY,
    );

    final bodyBounds = Rect.fromLTRB(
      cx - halfBody,
      topY,
      cx + halfBody,
      bottomY,
    );
    final pivot = Offset(cx, h * 0.50);

    // 1. High-speed clockwise shutter-blur sweep arcs behind the neck & heel.
    if (speed > 0.06) {
      _paintMotionStreaks(
        canvas: canvas,
        pivot: pivot,
        neckRadius: pivot.dy - (topY + h * 0.07),
        heelRadius: bottomY - pivot.dy - h * 0.05,
        bw: bw,
        speed: speed,
      );
    }

    // 2. Physically layered tabletop shadows (tight contact belly shadow +
    //    softer, further-offset hover shadow beneath the raised narrow neck).
    _paintTableShadowsAndCaustics(
      canvas: canvas,
      cx: cx,
      bw: bw,
      halfBody: halfBody,
      halfNeckTop: halfNeckTop,
      halfNeckBase: halfNeckBase,
      topY: topY,
      shoulderStartY: shoulderStartY,
      bodyStartY: bodyStartY,
      bottomY: bottomY,
      bottlePath: bottlePath,
      shadowDir: shadowDir,
      speed: speed,
    );

    // 3. Base translucent dark-emerald optical glass volume.
    final coreCenter = (0.50 + lightShift * 0.72).clamp(0.32, 0.68);
    canvas.drawPath(
      bottlePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xEE04100A), // Thick left glass edge absorption
            Color(0xEB0E3B25), // Deep emerald slope
            Color(0xDF1F6C46), // Translucent emerald body transmission
            Color(0xDA318F5E), // Luminous backlit jade center core
            Color(0xE6195738), // Mid shaded emerald curve
            Color(0xEE0A2B1B), // Deep far emerald wall
            Color(0xF2030D08), // Thick right glass edge absorption
          ],
          stops: [
            0.0,
            (coreCenter * 0.34).clamp(0.08, 0.24),
            (coreCenter * 0.72).clamp(0.22, 0.46),
            coreCenter,
            (coreCenter + (1.0 - coreCenter) * 0.32).clamp(0.50, 0.76),
            (coreCenter + (1.0 - coreCenter) * 0.70).clamp(0.74, 0.91),
            1.0,
          ],
        ).createShader(bodyBounds),
    );

    // Clip internal depth, refractions, punt base, foil collar, label, specular
    // studio ribbons, and chilled condensation droplets inside the glass edge.
    canvas.save();
    canvas.clipPath(bottlePath);

    // 4. Subtle ambient emerald radial luminance through the rounded shoulder &
    //    hollow upper waist where light crosses thinner glass chord paths.
    final bellyGlowRect = Rect.fromCenter(
      center: Offset(cx + lightSide * bw * 0.10, h * 0.50),
      width: bw * 0.86,
      height: h * 0.42,
    );
    canvas.drawOval(
      bellyGlowRect,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x526DE8A6), Color(0x22268052), Color(0x00072013)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(bellyGlowRect),
    );

    // Slightly warmer translucent depth tint pooling inside the lower torso.
    final lowerRect = Rect.fromLTRB(
      cx - halfBody,
      bodyStartY - h * 0.03,
      cx + halfBody,
      bottomY,
    );
    canvas.drawRect(
      lowerRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x00030D07),
            Color(0x2E061A0F),
            Color(0x64031009),
            Color(0x94020B06),
          ],
          stops: [0.0, 0.45, 0.82, 1.0],
        ).createShader(lowerRect),
    );

    // Subtle cool-shadow hollow bore running vertically down the slender neck.
    final boreRect = Rect.fromLTRB(
      cx - halfNeckTop * 0.58,
      topY + 2,
      cx + halfNeckTop * 0.58,
      shoulderStartY + h * 0.04,
    );
    canvas.drawRect(
      boreRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xBA020805), Color(0x4A061A10), Color(0x000C2E1D)],
        ).createShader(boreRect),
    );

    // 5. Internal Fresnel glass-wall refraction strips (gives unmistakable
    //    real glass wall thickness along both curved flanks).
    _paintInternalWallRefractions(
      canvas: canvas,
      cx: cx,
      bw: bw,
      halfBody: halfBody,
      halfNeckTop: halfNeckTop,
      halfNeckBase: halfNeckBase,
      collarBottomY: collarBottomY,
      shoulderStartY: shoulderStartY,
      bodyStartY: bodyStartY,
      heelStartY: heelStartY,
      lightSide: lightSide,
    );

    // 6. Molded solid glass base floor, domed concave punt refraction, and fine
    //    stippled resting-heel knurling dots.
    _paintPuntBase(
      canvas: canvas,
      cx: cx,
      bw: bw,
      halfBody: halfBody,
      heelStartY: heelStartY,
      bottomY: bottomY,
      lightSide: lightSide,
    );

    // 7. Delicate metallic champagne-bronze neck band ring (brand-free craft
    //    finish bridging tapered neck and rounded shoulders).
    _paintNeckFoilBand(
      canvas: canvas,
      cx: cx,
      bw: bw,
      halfNeckBase: halfNeckBase,
      bandTopY: h * 0.258,
      bandBottomY: h * 0.289,
      lightShift: lightShift,
    );

    // 8. Brand-free curved matte parchment wraparound waist label with dynamic
    //    cylindrical shading synchronized with world light direction.
    final labelTop = h * 0.562;
    final labelBottom = h * 0.752;
    _paintWrapLabel(
      canvas: canvas,
      cx: cx,
      bw: bw,
      halfBody: halfBody,
      labelTop: labelTop,
      labelBottom: labelBottom,
      lightShift: lightShift,
    );

    // 9. Molded upper locking transfer collar beneath the beveled crown lip.
    final collarRect = Rect.fromLTRB(
      cx - halfCollar * 1.05,
      collarTopY,
      cx + halfCollar * 1.05,
      collarBottomY,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(collarRect, Radius.circular(bw * 0.08)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: const [
            Color(0xD804120A),
            Color(0xCC2E8A5B),
            Color(0xE8B9F8D5),
            Color(0xCC1E613E),
            Color(0xE004120A),
          ],
          stops: [
            0.0,
            (0.24 + lightShift * 0.45).clamp(0.10, 0.36),
            (0.42 + lightShift * 0.55).clamp(0.24, 0.74),
            (0.70 + lightShift * 0.40).clamp(0.56, 0.88),
            1.0,
          ],
        ).createShader(collarRect),
    );
    // Crisp shadow crease tucked right under the locking transfer collar bead.
    canvas.drawLine(
      Offset(cx - halfCollar, collarBottomY + 0.8),
      Offset(cx + halfCollar, collarBottomY + 0.8),
      Paint()
        ..color = const Color(0xBB020905)
        ..strokeWidth = math.max(1.2, bw * 0.032),
    );

    // 10. Layered studio softbox specular reflections wrapping neck, shoulder,
    //     body, and heel — muted organically across the matte paper label.
    _paintSpecularHighlights(
      canvas: canvas,
      cx: cx,
      bw: bw,
      h: h,
      halfBody: halfBody,
      halfNeckTop: halfNeckTop,
      halfNeckBase: halfNeckBase,
      collarBottomY: collarBottomY,
      shoulderStartY: shoulderStartY,
      bodyStartY: bodyStartY,
      labelTop: labelTop,
      labelBottom: labelBottom,
      heelStartY: heelStartY,
      bounds: bodyBounds,
      lightSide: lightSide,
    );

    // 11. Micro condensation beads catching tiny dark under-shadows and crisp
    //     overhead highlight specks on the chilled glass surfaces.
    _paintCondensation(
      canvas: canvas,
      cx: cx,
      bw: bw,
      h: h,
      halfBody: halfBody,
      shadowDir: shadowDir,
    );

    canvas.restore();

    // 12. Ultra-fine Fresnel grazing perimeter edge sheen (replaces flat solid
    //     cartoon outlines; subtle luminous lime glint only when locked on).
    canvas.drawPath(
      bottlePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLanded ? 1.15 : 0.85
        ..shader = LinearGradient(
          begin: Alignment(lightSide * 0.9, -0.8),
          end: Alignment(-lightSide * 0.9, 0.9),
          colors: isLanded
              ? [
                  AppColors.lime.withValues(alpha: 0.90),
                  const Color(0x88A6F7CB),
                  accentGlow.withValues(alpha: 0.42),
                  const Color(0x6649B57D),
                ]
              : [
                  const Color(0x88C6FBE0),
                  const Color(0x4251B883),
                  accentGlow.withValues(alpha: 0.34),
                  const Color(0x38286B49),
                ],
        ).createShader(bodyBounds),
    );

    // 13. Beveled open glass crown mouth & deep hollow bore tip at 12 o'clock.
    _paintOpenBottleMouth(
      canvas: canvas,
      cx: cx,
      topY: topY,
      bw: bw,
      halfLip: halfLip,
      lightShift: lightShift,
    );
  }

  void _paintMotionStreaks({
    required Canvas canvas,
    required Offset pivot,
    required double neckRadius,
    required double heelRadius,
    required double bw,
    required double speed,
  }) {
    final sweep = (0.34 + speed * 0.96).clamp(0.0, 1.32);

    // Trail sweeps counter-clockwise behind the clockwise-moving bottle nose.
    // Use StrokeCap.butt plus padded zero-alpha gradient edges so Skia never
    // wraps pixels at angle 0 to the bright end stop (2π - ε).
    final startAngle = -math.pi / 2 - sweep;
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(startAngle);
    final localNeck = Rect.fromCircle(center: Offset.zero, radius: neckRadius);
    final localInner = Rect.fromCircle(
      center: Offset.zero,
      radius: neckRadius * 0.76,
    );
    final localHeel = Rect.fromCircle(center: Offset.zero, radius: heelRadius);

    canvas.drawArc(
      localNeck,
      0.02,
      sweep - 0.02,
      false,
      Paint()
        ..blendMode = BlendMode.screen
        ..style = PaintingStyle.stroke
        ..strokeWidth = bw * (0.24 + speed * 0.10)
        ..strokeCap = StrokeCap.butt
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
        ..shader = SweepGradient(
          startAngle: 0.0,
          endAngle: sweep,
          colors: [
            const Color(0x004CE892),
            const Color(0x004CE892),
            const Color(0xFF39D982).withValues(alpha: 0.24 * speed),
            const Color(0xFFD6FFE9).withValues(alpha: 0.48 * speed),
            const Color(0x00D6FFE9),
          ],
          stops: const [0.0, 0.08, 0.56, 0.94, 1.0],
        ).createShader(localNeck),
    );
    canvas.drawArc(
      localNeck,
      sweep * 0.30,
      sweep * 0.70,
      false,
      Paint()
        ..blendMode = BlendMode.screen
        ..style = PaintingStyle.stroke
        ..strokeWidth = bw * 0.06
        ..strokeCap = StrokeCap.butt
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6)
        ..shader = SweepGradient(
          startAngle: sweep * 0.28,
          endAngle: sweep,
          colors: [
            const Color(0x00E8FFF2),
            const Color(0xFFEFFFF6).withValues(alpha: 0.64 * speed),
            const Color(0x00EFFFF6),
          ],
          stops: const [0.0, 0.90, 1.0],
        ).createShader(localNeck),
    );
    canvas.drawArc(
      localInner,
      sweep * 0.24,
      sweep * 0.76,
      false,
      Paint()
        ..blendMode = BlendMode.screen
        ..style = PaintingStyle.stroke
        ..strokeWidth = bw * 0.085
        ..strokeCap = StrokeCap.butt
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..shader = SweepGradient(
          startAngle: sweep * 0.22,
          endAngle: sweep,
          colors: [
            const Color(0x006BF0A7),
            const Color(0xFFA6FBD0).withValues(alpha: 0.28 * speed),
            const Color(0x00A6FBD0),
          ],
          stops: const [0.0, 0.90, 1.0],
        ).createShader(localInner),
    );

    // Subtle opposing emerald trail sweeping behind the rounded bottle heel.
    final heelSweep = sweep * 0.68;
    canvas.rotate(math.pi + (sweep - heelSweep));
    canvas.drawArc(
      localHeel,
      0.02,
      heelSweep - 0.02,
      false,
      Paint()
        ..blendMode = BlendMode.screen
        ..style = PaintingStyle.stroke
        ..strokeWidth = bw * 0.19
        ..strokeCap = StrokeCap.butt
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
        ..shader = SweepGradient(
          startAngle: 0.0,
          endAngle: heelSweep,
          colors: [
            const Color(0x002FA367),
            const Color(0x002FA367),
            const Color(0xFF47C784).withValues(alpha: 0.28 * speed),
            const Color(0x0047C784),
          ],
          stops: const [0.0, 0.10, 0.90, 1.0],
        ).createShader(localHeel),
    );
    canvas.restore();
  }

  void _paintTableShadowsAndCaustics({
    required Canvas canvas,
    required double cx,
    required double bw,
    required double halfBody,
    required double halfNeckTop,
    required double halfNeckBase,
    required double topY,
    required double shoulderStartY,
    required double bodyStartY,
    required double bottomY,
    required Path bottlePath,
    required Offset shadowDir,
    required double speed,
  }) {
    final lift = 1.0 + speed * 0.55;

    // A. Broad ambient occlusion penumbra cast across the tabletop varnish.
    final broadShift = shadowDir * (bw * 0.155 * lift);
    canvas.save();
    canvas.translate(broadShift.dx, broadShift.dy);
    canvas.drawPath(
      bottlePath,
      Paint()
        ..color = Colors.black.withValues(alpha: isSpinning ? 0.38 : 0.48)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, bw * 0.22 * lift),
    );
    canvas.restore();

    // B. Elevated neck shadow (hovers slightly above table -> offset farther).
    final neckShift = shadowDir * (bw * 0.25 * lift);
    final neckShadow = Path()
      ..moveTo(cx - halfNeckTop, topY + 2)
      ..lineTo(cx + halfNeckTop, topY + 2)
      ..lineTo(cx + halfNeckBase * 1.05, shoulderStartY + 4)
      ..lineTo(cx - halfNeckBase * 1.05, shoulderStartY + 4)
      ..close();
    canvas.save();
    canvas.translate(neckShift.dx, neckShift.dy);
    canvas.drawPath(
      neckShadow,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.34)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, bw * 0.19 * lift),
    );
    canvas.restore();

    // C. Tight dark contact shadow under the cylindrical belly & heel touching
    //    the coaster surface.
    final contactShift = shadowDir * (bw * 0.052 * (1.0 + speed * 0.22));
    final contactRect = Rect.fromLTRB(
      cx - halfBody * 0.78 + contactShift.dx,
      bodyStartY - bw * 0.04 + contactShift.dy,
      cx + halfBody * 0.78 + contactShift.dx,
      bottomY + contactShift.dy,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(contactRect, Radius.circular(halfBody * 0.46)),
      Paint()
        ..color = Colors.black.withValues(alpha: isSpinning ? 0.56 : 0.74)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, bw * 0.075),
    );

    // D. Warm emerald translucent caustic light refracted *through* the glass
    //    cylinder onto the lacquered tabletop just opposite the key light.
    final causticShift = shadowDir * (bw * 0.26 * lift);
    final causticBody = Rect.fromCenter(
      center: Offset(
        cx + causticShift.dx,
        (shoulderStartY + bottomY) * 0.51 + causticShift.dy,
      ),
      width: bw * 0.56,
      height: (bottomY - shoulderStartY) * 0.72,
    );
    canvas.drawOval(
      causticBody,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = RadialGradient(
          colors: [
            (isLanded ? const Color(0xFF9AF58A) : const Color(0xFF4BE38D))
                .withValues(alpha: isLanded ? 0.38 : 0.27),
            const Color(0xFF1F9E5A).withValues(alpha: 0.11),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(causticBody),
    );

    final causticNeck = Rect.fromCenter(
      center: Offset(
        cx + shadowDir.dx * (bw * 0.31 * lift),
        (topY + shoulderStartY) * 0.56 + shadowDir.dy * (bw * 0.31 * lift),
      ),
      width: bw * 0.22,
      height: (shoulderStartY - topY) * 0.62,
    );
    canvas.drawOval(
      causticNeck,
      Paint()
        ..blendMode = BlendMode.screen
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, bw * 0.08)
        ..color = const Color(0xFF63EDA0).withValues(alpha: 0.20),
    );
  }

  void _paintInternalWallRefractions({
    required Canvas canvas,
    required double cx,
    required double bw,
    required double halfBody,
    required double halfNeckTop,
    required double halfNeckBase,
    required double collarBottomY,
    required double shoulderStartY,
    required double bodyStartY,
    required double heelStartY,
    required double lightSide,
  }) {
    Path flankCurve(double sign, double neckInset, double bodyInset) {
      return Path()
        ..moveTo(cx + sign * halfNeckTop * neckInset, collarBottomY + 3)
        ..lineTo(cx + sign * halfNeckBase * neckInset, shoulderStartY)
        ..cubicTo(
          cx + sign * halfNeckBase * (neckInset + 0.06),
          shoulderStartY + (bodyStartY - shoulderStartY) * 0.44,
          cx + sign * halfBody * (bodyInset + 0.03),
          shoulderStartY + (bodyStartY - shoulderStartY) * 0.46,
          cx + sign * halfBody * bodyInset,
          bodyStartY + 2,
        )
        ..lineTo(cx + sign * halfBody * bodyInset, heelStartY - 2);
    }

    final leftIntensity = (0.48 - lightSide * 0.22).clamp(0.22, 0.72);
    final rightIntensity = (0.48 + lightSide * 0.22).clamp(0.22, 0.72);
    final wallStroke = math.max(1.2, bw * 0.044);

    // Bright green internal-refraction pipe tucked right inside each thick wall.
    canvas.drawPath(
      flankCurve(-1, 0.76, 0.855),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = wallStroke
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, bw * 0.018)
        ..color = const Color(0xFF6EF0AA).withValues(alpha: leftIntensity),
    );
    canvas.drawPath(
      flankCurve(1, 0.76, 0.855),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = wallStroke
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, bw * 0.018)
        ..color = Color.lerp(
          const Color(0xFF69EAA5),
          accentGlow,
          0.32,
        )!.withValues(alpha: rightIntensity),
    );

    // Warm dark-room outer neon rim bounce kissing the shadow flank.
    final shadowSign = lightSide <= 0 ? 1.0 : -1.0;
    canvas.drawPath(
      flankCurve(shadowSign, 0.88, 0.935),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9, bw * 0.025)
        ..color = (isLanded ? AppColors.lime : accentGlow).withValues(
          alpha: isLanded ? 0.54 : 0.36,
        ),
    );
  }

  void _paintPuntBase({
    required Canvas canvas,
    required double cx,
    required double bw,
    required double halfBody,
    required double heelStartY,
    required double bottomY,
    required double lightSide,
  }) {
    // Solid thick heavy glass floor disc across the resting base.
    final baseBand = Rect.fromLTRB(
      cx - halfBody,
      heelStartY - bw * 0.02,
      cx + halfBody,
      bottomY + 2,
    );
    canvas.drawRect(
      baseBand,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x14082616), Color(0x96145334), Color(0xCC04140B)],
        ).createShader(baseBand),
    );

    // Internal luminous concave glass punt dome catching refracted light.
    final puntGlow = Rect.fromCenter(
      center: Offset(cx + lightSide * bw * 0.06, bottomY - bw * 0.09),
      width: bw * 0.82,
      height: bw * 0.36,
    );
    canvas.drawOval(
      puntGlow,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x92A6FCD0), Color(0x46329B64), Color(0x00061B10)],
          stops: [0.0, 0.56, 1.0],
        ).createShader(puntGlow),
    );

    // Sharp beveled glass punt meniscus arch.
    final archRect = Rect.fromCenter(
      center: Offset(cx, bottomY + bw * 0.015),
      width: bw * 0.72,
      height: bw * 0.31,
    );
    canvas.drawArc(
      archRect,
      math.pi * 1.10,
      math.pi * 0.80,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.3, bw * 0.042)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x99BAFFE0),
    );

    // Crisp inner heel reflection lip just above bottom curve.
    final lowerArc = Rect.fromCenter(
      center: Offset(cx, bottomY - bw * 0.03),
      width: bw * 0.86,
      height: bw * 0.14,
    );
    canvas.drawArc(
      lowerArc,
      math.pi * 0.08,
      math.pi * 0.84,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, bw * 0.026)
        ..color = const Color(0x667DEAB1),
    );

    // Subtle molded glass stippling/knurling beads along the heel curve.
    final knurlPaint = Paint()
      ..color = const Color(0xFFBFFFE0).withValues(alpha: 0.34);
    const dotCount = 9;
    final knurlY = bottomY - bw * 0.075;
    for (var i = 0; i < dotCount; i++) {
      final frac = -0.68 + (1.36 * i / (dotCount - 1));
      final edgeFade = 1.0 - (frac.abs() * 0.55);
      canvas.drawCircle(
        Offset(cx + halfBody * frac, knurlY + frac * frac * bw * 0.028),
        math.max(0.65, bw * 0.016 * edgeFade),
        knurlPaint,
      );
    }
  }

  void _paintNeckFoilBand({
    required Canvas canvas,
    required double cx,
    required double bw,
    required double halfNeckBase,
    required double bandTopY,
    required double bandBottomY,
    required double lightShift,
  }) {
    final curveDip = bw * 0.034;
    final leftX = cx - halfNeckBase;
    final rightX = cx + halfNeckBase;
    final path = Path()
      ..moveTo(leftX, bandTopY)
      ..quadraticBezierTo(cx, bandTopY + curveDip, rightX, bandTopY)
      ..lineTo(rightX, bandBottomY)
      ..quadraticBezierTo(cx, bandBottomY + curveDip, leftX, bandBottomY)
      ..close();

    final rect = Rect.fromLTRB(leftX, bandTopY, rightX, bandBottomY + curveDip);
    // Subtle dark drop crease underneath foil strip.
    canvas.drawPath(
      path.shift(const Offset(0, 1.1)),
      Paint()..color = const Color(0x88020A05),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: const [
            Color(0xFF4A381D),
            Color(0xFFB38E4F),
            Color(0xFFF3DEAF),
            Color(0xFFC29B58),
            Color(0xFF3E2E16),
          ],
          stops: [
            0.0,
            (0.24 + lightShift * 0.45).clamp(0.10, 0.38),
            (0.46 + lightShift * 0.55).clamp(0.26, 0.74),
            (0.74 + lightShift * 0.40).clamp(0.58, 0.88),
            1.0,
          ],
        ).createShader(rect),
    );
    // Thin burgundy-coral center pinstripe woven through the foil collar.
    final midY = (bandTopY + bandBottomY) * 0.5;
    final stripe = Path()
      ..moveTo(leftX, midY)
      ..quadraticBezierTo(cx, midY + curveDip, rightX, midY);
    canvas.drawPath(
      stripe,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.85, bw * 0.022)
        ..color = const Color(0xBB3B1325),
    );
  }

  void _paintWrapLabel({
    required Canvas canvas,
    required double cx,
    required double bw,
    required double halfBody,
    required double labelTop,
    required double labelBottom,
    required double lightShift,
  }) {
    final inset = bw * 0.042;
    final leftX = cx - halfBody + inset;
    final rightX = cx + halfBody - inset;
    // Gentle downward bow giving convincing cylindrical wrap perspective.
    final arch = bw * 0.046;

    final labelPath = Path()
      ..moveTo(leftX, labelTop)
      ..quadraticBezierTo(cx, labelTop + arch, rightX, labelTop)
      ..lineTo(rightX, labelBottom)
      ..quadraticBezierTo(cx, labelBottom + arch, leftX, labelBottom)
      ..close();

    final rect = Rect.fromLTRB(leftX, labelTop, rightX, labelBottom + arch);

    // Subtle dark contact seam outlining the die-cut matte paper edge.
    canvas.drawPath(
      labelPath.shift(const Offset(0, 1.3)),
      Paint()
        ..color = const Color(0x88020A06)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4),
    );

    // Warm antique parchment wrapped cleanly around a lit cylinder.
    final peak = (0.44 + lightShift * 0.56).clamp(0.24, 0.76);
    canvas.drawPath(
      labelPath,
      Paint()
        ..shader = LinearGradient(
          colors: const [
            Color(0xEB6B6257),
            Color(0xF7C9BFA9),
            Color(0xFFFAF3E6),
            Color(0xF7DFD5C2),
            Color(0xEB5E564C),
          ],
          stops: [
            0.0,
            (peak * 0.48).clamp(0.10, 0.36),
            peak,
            (peak + (1.0 - peak) * 0.52).clamp(0.62, 0.89),
            1.0,
          ],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(labelPath);

    // Fine top & bottom antique-gold + charcoal double editorial border rules.
    void drawArchedRule(double y, Color color, double strokeWidth) {
      final p = Path()
        ..moveTo(leftX + 1.5, y)
        ..quadraticBezierTo(cx, y + arch, rightX - 1.5, y);
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..color = color,
      );
    }

    drawArchedRule(labelTop + bw * 0.065, const Color(0xCCA68142), 1.4);
    drawArchedRule(labelTop + bw * 0.105, const Color(0x661C1528), 0.7);
    drawArchedRule(labelBottom - bw * 0.105, const Color(0x661C1528), 0.7);
    drawArchedRule(labelBottom - bw * 0.065, const Color(0xCCA68142), 1.4);

    // Minimalist brand-free geometric crest medallion at label waist center.
    final midY = (labelTop + labelBottom) * 0.5 + arch * 0.48;
    final crestR = bw * 0.165;
    canvas.drawCircle(
      Offset(cx, midY),
      crestR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0x998C6931),
    );

    final star = Path();
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * (math.pi / 4);
      final r = i.isEven ? crestR * 0.74 : crestR * 0.28;
      final pt = Offset(cx + math.cos(a) * r, midY + math.sin(a) * r);
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xD91A1326));
    canvas.drawCircle(
      Offset(cx, midY),
      crestR * 0.17,
      Paint()..color = AppColors.coral.withValues(alpha: 0.90),
    );

    // Faint flanking hairline dashes (pure geometric ornament, no brand text).
    final dashPaint = Paint()
      ..color = const Color(0x661A1326)
      ..strokeWidth = 0.85
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - crestR * 1.9, midY - 0.5),
      Offset(cx - crestR * 1.25, midY),
      dashPaint,
    );
    canvas.drawLine(
      Offset(cx + crestR * 1.25, midY),
      Offset(cx + crestR * 1.9, midY - 0.5),
      dashPaint,
    );

    canvas.restore();
  }

  void _paintSpecularHighlights({
    required Canvas canvas,
    required double cx,
    required double bw,
    required double h,
    required double halfBody,
    required double halfNeckTop,
    required double halfNeckBase,
    required double collarBottomY,
    required double shoulderStartY,
    required double bodyStartY,
    required double labelTop,
    required double labelBottom,
    required double heelStartY,
    required Rect bounds,
    required double lightSide,
  }) {
    // Anchor specular strip on the world-lit flank, gliding smoothly across the
    // cylinder within [-0.62, +0.62] as the bottle spins.
    final s = (lightSide * 0.52).clamp(-0.60, 0.60);
    final edgeLead = s >= 0 ? s + 0.10 : s - 0.10;
    final edgeTrail = s >= 0 ? s - 0.14 : s + 0.14;

    Path buildRibbon(double fA, double fB, double yTop, double yBottom) {
      double widthAt(double y) {
        if (y <= shoulderStartY) {
          final u = ((y - collarBottomY) / (shoulderStartY - collarBottomY))
              .clamp(0.0, 1.0);
          return halfNeckTop + (halfNeckBase - halfNeckTop) * u;
        }
        if (y >= bodyStartY) return halfBody;
        final u = ((y - shoulderStartY) / (bodyStartY - shoulderStartY)).clamp(
          0.0,
          1.0,
        );
        final smooth = u * u * (3.0 - 2.0 * u);
        return halfNeckBase + (halfBody - halfNeckBase) * smooth;
      }

      const steps = 18;
      final path = Path();
      for (var i = 0; i <= steps; i++) {
        final y = yTop + (yBottom - yTop) * (i / steps);
        final x = cx + widthAt(y) * fA;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      for (var i = steps; i >= 0; i--) {
        final y = yTop + (yBottom - yTop) * (i / steps);
        final x = cx + widthAt(y) * fB;
        path.lineTo(x, y);
      }
      path.close();
      return path;
    }

    // A. Upper glass broad softbox sheen (collar down to label top edge).
    canvas.drawPath(
      buildRibbon(edgeLead, edgeTrail, collarBottomY + 2, labelTop - 1),
      Paint()
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, bw * 0.036)
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.44),
            Colors.white.withValues(alpha: 0.24),
            Colors.white.withValues(alpha: 0.56), // Shoulder upward curvature
            Colors.white.withValues(alpha: 0.28),
          ],
          stops: const [0.0, 0.46, 0.72, 1.0],
        ).createShader(bounds),
    );

    // B. Crisp narrow window catchlight gliding along the bare neck & shoulder.
    final fineA = (s + (s >= 0 ? 0.055 : -0.055)).clamp(-0.74, 0.74);
    final fineB = (s - (s >= 0 ? 0.025 : -0.025)).clamp(-0.74, 0.74);
    canvas.drawPath(
      buildRibbon(fineA, fineB, collarBottomY + 3, labelTop - 2),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.72),
            Colors.white.withValues(alpha: 0.42),
            Colors.white.withValues(alpha: 0.86),
            Colors.white.withValues(alpha: 0.36),
          ],
          stops: const [0.0, 0.42, 0.70, 1.0],
        ).createShader(bounds),
    );

    // C. Faint muted gloss wash across the matte parchment paper label (real
    //    paper diffuses overhead light softly instead of forming mirror streaks).
    canvas.drawPath(
      buildRibbon(edgeLead, edgeTrail, labelTop, labelBottom + bw * 0.03),
      Paint()
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, bw * 0.05)
        ..color = Colors.white.withValues(alpha: 0.08),
    );

    // D. Resumed glossy glass reflection beneath the label down to the heel.
    canvas.drawPath(
      buildRibbon(edgeLead, edgeTrail, labelBottom + bw * 0.02, heelStartY + 1),
      Paint()
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, bw * 0.032)
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: 0.30),
                Colors.white.withValues(alpha: 0.46),
                Colors.white.withValues(alpha: 0.14),
              ],
            ).createShader(
              Rect.fromLTRB(
                cx - halfBody,
                labelBottom,
                cx + halfBody,
                heelStartY,
              ),
            ),
    );
    canvas.drawPath(
      buildRibbon(fineA, fineB, labelBottom + bw * 0.03, heelStartY - 2),
      Paint()..color = Colors.white.withValues(alpha: 0.46),
    );

    // E. Intense elliptical overhead pendant-bulb hotspot gleaming on the
    //    convex curved bottle shoulder.
    final hotspotCenter = Offset(
      cx + halfBody * (s * 0.92),
      shoulderStartY + (bodyStartY - shoulderStartY) * 0.48,
    );
    canvas.save();
    canvas.translate(hotspotCenter.dx, hotspotCenter.dy);
    canvas.rotate(-s * 0.46);
    final haloRect = Rect.fromCenter(
      center: Offset.zero,
      width: bw * 0.24,
      height: h * 0.072,
    );
    canvas.drawOval(
      haloRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.88),
            const Color(0xFFD9FFF0).withValues(alpha: 0.34),
            Colors.transparent,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(haloRect),
    );
    canvas.restore();

    // F. Secondary crisp pinpoint glint reflecting off the far curved shoulder.
    final farX = cx - halfBody * (s * 0.86 + (s >= 0 ? 0.16 : -0.16));
    final farY = shoulderStartY + (bodyStartY - shoulderStartY) * 0.56;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(farX, farY),
        width: bw * 0.085,
        height: h * 0.034,
      ),
      Paint()
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, bw * 0.015)
        ..color = AppColors.warmCream.withValues(alpha: 0.36),
    );
  }

  void _paintCondensation({
    required Canvas canvas,
    required double cx,
    required double bw,
    required double h,
    required double halfBody,
    required Offset shadowDir,
  }) {
    final shadowPaint = Paint()..color = const Color(0x52020A06);
    final bodyPaint = Paint()..color = const Color(0x28D7FFEC);
    final glintPaint = Paint()..color = Colors.white.withValues(alpha: 0.56);

    for (final (xf, yf, rf) in _condensationDrops) {
      final r = (bw * rf).clamp(0.8, 2.4);
      final pos = Offset(cx + halfBody * xf, h * yf);
      canvas.drawCircle(pos + shadowDir * (r * 0.52), r * 0.98, shadowPaint);
      canvas.drawCircle(pos, r, bodyPaint);
      canvas.drawCircle(pos - shadowDir * (r * 0.38), r * 0.36, glintPaint);
    }
  }

  void _paintOpenBottleMouth({
    required Canvas canvas,
    required double cx,
    required double topY,
    required double bw,
    required double halfLip,
    required double lightShift,
  }) {
    final mouthHeight = math.max(6.2, bw * 0.145);
    final mouthCenter = Offset(cx, topY + mouthHeight * 0.44);
    final outerLipRect = Rect.fromCenter(
      center: mouthCenter,
      width: halfLip * 2.08,
      height: mouthHeight,
    );

    // Subtle dark groove immediately beneath the thick rounded pouring lip.
    canvas.drawLine(
      Offset(cx - halfLip * 0.92, topY + mouthHeight * 1.18),
      Offset(cx + halfLip * 0.92, topY + mouthHeight * 1.18),
      Paint()
        ..color = const Color(0xAA020905)
        ..strokeWidth = 1.0,
    );

    // Rounded thick translucent emerald pouring finish rim.
    final shineStop = (0.42 + lightShift * 0.58).clamp(0.20, 0.80);
    canvas.drawOval(
      outerLipRect,
      Paint()
        ..shader = LinearGradient(
          colors: const [
            Color(0xFF0A2618),
            Color(0xFF2D8C5C),
            Color(0xFFD5FFEA),
            Color(0xFF287D52),
            Color(0xFF081F13),
          ],
          stops: [
            0.0,
            (shineStop * 0.5).clamp(0.08, 0.36),
            shineStop,
            (shineStop + (1.0 - shineStop) * 0.5).clamp(0.62, 0.90),
            1.0,
          ],
        ).createShader(outerLipRect),
    );

    // Crisp outer beveled crown rim glint.
    canvas.drawOval(
      outerLipRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLanded ? 1.35 : 0.95
        ..color = isLanded ? AppColors.lime : const Color(0xCCCBFFE5),
    );

    // Dark recessed hollow bottle mouth opening.
    final innerBoreRect = Rect.fromCenter(
      center: mouthCenter,
      width: halfLip * 1.18,
      height: mouthHeight * 0.52,
    );
    canvas.drawOval(
      innerBoreRect,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF010402), Color(0xFF06160E), Color(0xFF16472F)],
          stops: [0.0, 0.68, 1.0],
        ).createShader(innerBoreRect),
    );

    // Tiny white specular crescent grazing the lit side of the glass mouth.
    canvas.drawArc(
      outerLipRect.deflate(0.8),
      -math.pi * 0.78 + lightShift * 0.9,
      math.pi * 0.42,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.1, bw * 0.026)
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.92),
    );

    // Subtle crisp sparkle pinpoint on the bottle nose once locked onto a seat.
    if (isLanded) {
      final spark = Offset(cx, topY);
      canvas.drawCircle(
        spark,
        bw * 0.14,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.lime.withValues(alpha: 0.72),
              AppColors.lime.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: spark, radius: bw * 0.14)),
      );
      canvas.drawCircle(spark, 1.9, Paint()..color = Colors.white);
    }
  }

  Path _buildBottlePath({
    required double cx,
    required double halfBody,
    required double halfNeckTop,
    required double halfNeckBase,
    required double halfLip,
    required double halfCollar,
    required double topY,
    required double lipBottomY,
    required double collarTopY,
    required double collarBottomY,
    required double shoulderStartY,
    required double bodyStartY,
    required double heelStartY,
    required double bottomY,
  }) {
    final shoulderSpan = bodyStartY - shoulderStartY;
    return Path()
      ..moveTo(cx - halfLip, topY + 2.6)
      ..lineTo(cx + halfLip, topY + 2.6)
      ..quadraticBezierTo(
        cx + halfLip * 1.04,
        lipBottomY,
        cx + halfNeckTop,
        collarTopY,
      )
      ..quadraticBezierTo(
        cx + halfCollar * 1.05,
        (collarTopY + collarBottomY) * 0.5,
        cx + halfNeckTop * 1.01,
        collarBottomY + 1.4,
      )
      ..lineTo(cx + halfNeckBase, shoulderStartY)
      ..cubicTo(
        cx + halfNeckBase * 1.06,
        shoulderStartY + shoulderSpan * 0.46,
        cx + halfBody,
        shoulderStartY + shoulderSpan * 0.42,
        cx + halfBody,
        bodyStartY,
      )
      ..lineTo(cx + halfBody, heelStartY)
      ..cubicTo(
        cx + halfBody,
        bottomY - 2.6,
        cx + halfBody * 0.85,
        bottomY,
        cx + halfBody * 0.62,
        bottomY,
      )
      ..quadraticBezierTo(cx, bottomY + 1.8, cx - halfBody * 0.62, bottomY)
      ..cubicTo(
        cx - halfBody * 0.85,
        bottomY,
        cx - halfBody,
        bottomY - 2.6,
        cx - halfBody,
        heelStartY,
      )
      ..lineTo(cx - halfBody, bodyStartY)
      ..cubicTo(
        cx - halfBody,
        shoulderStartY + shoulderSpan * 0.42,
        cx - halfNeckBase * 1.06,
        shoulderStartY + shoulderSpan * 0.46,
        cx - halfNeckBase,
        shoulderStartY,
      )
      ..lineTo(cx - halfNeckTop * 1.01, collarBottomY + 1.4)
      ..quadraticBezierTo(
        cx - halfCollar * 1.05,
        (collarTopY + collarBottomY) * 0.5,
        cx - halfNeckTop,
        collarTopY,
      )
      ..quadraticBezierTo(
        cx - halfLip * 1.04,
        lipBottomY,
        cx - halfLip,
        topY + 2.6,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant PartyBottlePainter oldDelegate) =>
      oldDelegate.isSpinning != isSpinning ||
      oldDelegate.isLanded != isLanded ||
      oldDelegate.bottleAngle != bottleAngle ||
      oldDelegate.spinVelocity != spinVelocity ||
      oldDelegate.accentGlow != accentGlow;
}
