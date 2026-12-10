import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// Lightweight finite burst of neon confetti ribbons & sparks fired behind or
/// around a celebratory reveal card (bottle lock-on, unanimous winner, recap).
///
/// Automatically completes within [AppMotion.celebrationBurst] (or skips under
/// reduced-motion) so it never loops indefinitely or stalls widget tests.
class CelebrationBurstOverlay extends StatefulWidget {
  const CelebrationBurstOverlay({
    super.key,
    required this.burstKey,
    this.colors = const [
      AppColors.lime,
      AppColors.coral,
      AppColors.flaskMagenta,
      AppColors.electricPurple,
      AppColors.arcadeMint,
      AppColors.warmCream,
    ],
    this.particleCount = 22,
  });

  final Object burstKey;
  final List<Color> colors;
  final int particleCount;

  @override
  State<CelebrationBurstOverlay> createState() =>
      _CelebrationBurstOverlayState();
}

class _CelebrationBurstOverlayState extends State<CelebrationBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.celebrationBurst,
  );
  late List<_BurstParticle> _particles = _buildParticles(
    widget.burstKey.hashCode,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant CelebrationBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.burstKey != widget.burstKey) {
      _particles = _buildParticles(widget.burstKey.hashCode);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<_BurstParticle> _buildParticles(int seed) {
    final rng = math.Random(seed);
    return List.generate(widget.particleCount, (index) {
      final angle =
          (index / widget.particleCount) * math.pi * 2 +
          (rng.nextDouble() - 0.5) * 0.35;
      return _BurstParticle(
        angle: angle,
        distance: 0.28 + rng.nextDouble() * 0.32,
        size: 4.5 + rng.nextDouble() * 5.0,
        spin: (rng.nextDouble() - 0.5) * 6.0,
        color: widget.colors[index % widget.colors.length],
        isDiamond: index % 3 == 0,
      );
    }, growable: false);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return ExcludeSemantics(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            if (t >= 1.0) return const SizedBox.shrink();
            return CustomPaint(
              painter: _BurstPainter(progress: t, particles: _particles),
            );
          },
        ),
      ),
    );
  }
}

class _BurstParticle {
  const _BurstParticle({
    required this.angle,
    required this.distance,
    required this.size,
    required this.spin,
    required this.color,
    required this.isDiamond,
  });

  final double angle;
  final double distance;
  final double size;
  final double spin;
  final Color color;
  final bool isDiamond;
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter({required this.progress, required this.particles});

  final double progress;
  final List<_BurstParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOutCubic.transform(progress);
    final opacity = (1.0 - math.pow(progress, 2.2)).clamp(0.0, 1.0);
    final origin = Offset(size.width / 2, size.height * 0.44);
    final span = math.min(size.width, size.height);

    for (final p in particles) {
      final r = span * p.distance * eased;
      final gravity = 28.0 * progress * progress;
      final pos = Offset(
        origin.dx + math.cos(p.angle) * r,
        origin.dy + math.sin(p.angle) * r + gravity,
      );
      final paint = Paint()..color = p.color.withValues(alpha: opacity);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.spin * progress);
      if (p.isDiamond) {
        final d = p.size * 0.65;
        final path = Path()
          ..moveTo(0, -d)
          ..lineTo(d * 0.75, 0)
          ..lineTo(0, d)
          ..lineTo(-d * 0.75, 0)
          ..close();
        canvas.drawPath(path, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size * 1.25,
              height: p.size * 0.56,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
