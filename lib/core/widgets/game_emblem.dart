import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models/game_definition.dart';
import '../theme/app_colors.dart';

/// Custom-painted distinctive visual emblem for each of the three games.
class GameEmblem extends StatelessWidget {
  const GameEmblem({super.key, required this.gameId, this.size = 56});

  final GameId gameId;
  final double size;

  Color get accent => switch (gameId) {
    GameId.whosThat => AppColors.electricPurple,
    GameId.dareRoulette => AppColors.coral,
    GameId.impostor => AppColors.lime,
  };

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(
            color: accent.withValues(alpha: 0.55),
            width: 1.25,
          ),
        ),
        child: CustomPaint(
          painter: _GameEmblemPainter(gameId: gameId, accent: accent),
        ),
      ),
    );
  }
}

class _GameEmblemPainter extends CustomPainter {
  const _GameEmblemPainter({required this.gameId, required this.accent});

  final GameId gameId;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    switch (gameId) {
      case GameId.whosThat:
        _paintWhosThat(canvas, size);
      case GameId.dareRoulette:
        _paintDareRoulette(canvas, size);
      case GameId.impostor:
        _paintImpostor(canvas, size);
    }
  }

  /// Two fanned secret voting cards with a lime spotlight dot.
  void _paintWhosThat(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.save();
    canvas.translate(w * 0.44, h * 0.52);
    canvas.rotate(-0.22);
    final backCard = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w * 0.38, height: h * 0.48),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(
      backCard,
      Paint()..color = AppColors.warmCream.withValues(alpha: 0.28),
    );
    canvas.restore();

    canvas.save();
    canvas.translate(w * 0.56, h * 0.5);
    canvas.rotate(0.14);
    final frontCard = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w * 0.4, height: h * 0.5),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(frontCard, Paint()..color = accent);
    // Question dot motif on front card.
    canvas.drawCircle(
      Offset(0, -h * 0.06),
      w * 0.075,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.05,
    );
    canvas.drawCircle(
      Offset(0, h * 0.11),
      w * 0.036,
      Paint()..color = AppColors.lime,
    );
    canvas.restore();
  }

  /// Circular roulette ring + angled stylized party bottle pointing out.
  void _paintDareRoulette(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.34;

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = accent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // 4 player dots around the ring.
    for (var i = 0; i < 4; i++) {
      final a = -math.pi / 2 + i * (math.pi / 2);
      final dot = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      canvas.drawCircle(
        dot,
        size.width * 0.048,
        Paint()..color = i == 0 ? AppColors.lime : AppColors.warmCream,
      );
    }

    // Mini bottle pointing top-right.
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(0.55);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, size.height * 0.06),
        width: size.width * 0.18,
        height: size.height * 0.28,
      ),
      Radius.circular(size.width * 0.06),
    );
    canvas.drawRRect(body, Paint()..color = accent);
    final neck = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, -size.height * 0.12),
        width: size.width * 0.08,
        height: size.height * 0.16,
      ),
      Radius.circular(size.width * 0.03),
    );
    canvas.drawRRect(neck, Paint()..color = AppColors.warmCream);
    canvas.drawCircle(
      Offset(0, -size.height * 0.21),
      size.width * 0.04,
      Paint()..color = AppColors.lime,
    );
    canvas.restore();
  }

  /// Undercover visor / domino mask emblem in Neon Lime & Electric Purple.
  void _paintImpostor(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final mask = Path()
      ..moveTo(w * 0.18, h * 0.48)
      ..quadraticBezierTo(w * 0.34, h * 0.28, w * 0.5, h * 0.42)
      ..quadraticBezierTo(w * 0.66, h * 0.28, w * 0.82, h * 0.48)
      ..quadraticBezierTo(w * 0.78, h * 0.72, w * 0.57, h * 0.64)
      ..quadraticBezierTo(w * 0.5, h * 0.58, w * 0.43, h * 0.64)
      ..quadraticBezierTo(w * 0.22, h * 0.72, w * 0.18, h * 0.48)
      ..close();

    canvas.drawPath(mask, Paint()..color = accent);

    // Two sly eye cutouts.
    final eyePaint = Paint()..color = AppColors.midnight;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.37, h * 0.5),
        width: w * 0.15,
        height: h * 0.1,
      ),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.63, h * 0.5),
        width: w * 0.15,
        height: h * 0.1,
      ),
      eyePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GameEmblemPainter oldDelegate) =>
      oldDelegate.gameId != gameId || oldDelegate.accent != accent;
}
