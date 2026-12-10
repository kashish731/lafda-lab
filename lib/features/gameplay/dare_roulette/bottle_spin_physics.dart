import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Physical spin response mapping normalized animation progress `[0, 1]` to
/// rotational progress `[0, 1]`, strictly pinned at `0.0` and `1.0`.
///
/// Models a real glass bottle flicked across a smooth lacquered tabletop:
/// 1. **Wrist-flick launch (`0.00..0.10`):** rapid acceleration from rest up to
///    peak angular velocity with a smooth transition into coasting.
/// 2. **Heavy glass coast & friction decay (`0.10..0.88`):** continuous
///    exponential-like deceleration with a suspenseful slow tail creep across
///    the final seats.
/// 3. **Final settle & micro-rock (`0.88..1.00`):** gentle damped overshoot
///    (`~+0.0038` normalized, roughly `7°–9°` on a 5–7 turn spin) rolling back
///    smoothly onto the predetermined target angle (`1.0`).
class RealisticBottleSpinCurve extends Curve {
  const RealisticBottleSpinCurve();

  static const Curve _launchAndDecay = Cubic(0.18, 0.04, 0.14, 1.0);

  @override
  double transformInternal(double t) {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;

    // Slight S-curve punch inside the very opening wrist release while keeping
    // the curve smooth and monotonic across the coast phase.
    final base = _launchAndDecay.transformInternal(t);
    if (t <= 0.87) return base;

    final u = (t - 0.87) / 0.13; // 0..1 across final glass settle.
    final envelope = (1.0 - u) * (1.0 - u) * math.sin(u * math.pi);
    final rock = 0.0046 * math.sin(u * math.pi * 1.85) * envelope;
    return base + rock;
  }
}

/// Instantaneous visual motion telemetry sampled from the bottle spin timeline
/// without ever influencing the engine's predetermined target player.
class BottleSpinTelemetry {
  const BottleSpinTelemetry({
    required this.normalizedSpeed,
    required this.wobbleOffset,
    required this.wobbleScaleX,
  });

  static const BottleSpinTelemetry resting = BottleSpinTelemetry(
    normalizedSpeed: 0.0,
    wobbleOffset: Offset.zero,
    wobbleScaleX: 1.0,
  );

  /// Normalized instantaneous angular speed in `[0, 1]` used for subtle shadow
  /// lift and high-speed shutter streak arcs around the spinning glass neck.
  final double normalizedSpeed;

  /// Tiny sub-2px tabletop nutation shift representing a physical bottle
  /// rocking slightly along its cylindrical shoulder seam during release and
  /// slow friction grab. Always returns cleanly to [Offset.zero] at rest and at
  /// `t = 1.0`.
  final Offset wobbleOffset;

  /// Subtle width breathing (`0.985..1.015`) evoking gentle off-axis glass
  /// roll on a hard flat surface as the bottle settles.
  final double wobbleScaleX;

  /// Computes [BottleSpinTelemetry] at raw controller progress `t` in `[0, 1]`.
  static BottleSpinTelemetry sample({
    required double t,
    required Curve curve,
    required bool isSpinning,
    required bool reducedMotion,
  }) {
    if (!isSpinning || reducedMotion || t <= 0.0 || t >= 1.0) {
      return resting;
    }

    const dt = 0.006;
    final t0 = (t - dt).clamp(0.0, 1.0);
    final t1 = (t + dt).clamp(0.0, 1.0);
    final span = math.max(1e-5, t1 - t0);
    final slope = (curve.transform(t1) - curve.transform(t0)).abs() / span;

    // Peak derivative of RealisticBottleSpinCurve sits near ~2.6.
    final speed = (slope / 2.4).clamp(0.0, 1.0);

    // Two subtle wobble envelopes: crisp finger-release jitter early on, and
    // low-frequency glass settling roll right before friction stops rotation.
    final earlyPulse = t < 0.24 ? math.sin((t / 0.24) * math.pi) * 1.15 : 0.0;
    final latePulse = t > 0.68
        ? math.sin(((t - 0.68) / 0.32) * math.pi) * (1.0 - t) * 4.4
        : 0.0;
    final amp = (earlyPulse + latePulse).clamp(0.0, 2.0);
    final phase = t * math.pi * 22.0;

    return BottleSpinTelemetry(
      normalizedSpeed: speed,
      wobbleOffset: Offset(math.cos(phase) * amp, math.sin(phase * 1.13) * amp),
      wobbleScaleX: 1.0 + math.sin(phase * 0.72) * amp * 0.008,
    );
  }
}
