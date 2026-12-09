import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/games/bottle_spin_math.dart';
import '../../../../domain/models/player.dart';
import 'bottle_painter.dart';

/// Circular Spin-the-Bottle playing table with players seated evenly around
/// the ring and a custom-painted bottle anchored at the centre.
class BottleSpinnerArena extends StatelessWidget {
  const BottleSpinnerArena({
    super.key,
    required this.players,
    required this.bottleAngle,
    required this.isSpinning,
    required this.highlightedPlayerIndex,
    this.sweptPlayerIndex,
  });

  final List<Player> players;

  /// Current clockwise rotation in radians (`0` = 12 o'clock).
  final double bottleAngle;
  final bool isSpinning;

  /// Index of the chosen player after landing (strong spotlight).
  final int? highlightedPlayerIndex;

  /// Index of the sector currently swept by the bottle tip during a spin.
  final int? sweptPlayerIndex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 340.0;
        final arenaSize = maxWidth.clamp(270.0, 380.0);
        final center = arenaSize / 2;
        final avatarSize = players.length >= 7 ? 40.0 : 48.0;
        final nodeWidth = players.length >= 7 ? 74.0 : 84.0;
        final ringRadius = (arenaSize / 2) - (nodeWidth * 0.56);
        final bottleHeight = (ringRadius * 1.18).clamp(108.0, 152.0);
        final bottleWidth = bottleHeight * 0.52;

        return Center(
          child: SizedBox(
            key: const Key('bottle-spinner-arena'),
            width: arenaSize,
            height: arenaSize,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Circular dark tabletop rings & directional sector glow.
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TabletopPainter(
                      ringRadius: ringRadius,
                      playerCount: players.length,
                      activeSectorIndex: isSpinning
                          ? sweptPlayerIndex
                          : highlightedPlayerIndex,
                      isLanded: !isSpinning && highlightedPlayerIndex != null,
                    ),
                  ),
                ),

                // Players arranged evenly around the circle.
                for (final (index, player) in players.indexed)
                  _buildPlayerNode(
                    context: context,
                    player: player,
                    index: index,
                    center: center,
                    ringRadius: ringRadius,
                    avatarSize: avatarSize,
                    nodeWidth: nodeWidth,
                  ),

                // Centre spinning bottle.
                Positioned(
                  left: center - bottleWidth / 2,
                  top: center - bottleHeight / 2,
                  width: bottleWidth,
                  height: bottleHeight,
                  child: Transform.rotate(
                    key: const Key('bottle-transform'),
                    angle: bottleAngle,
                    child: CustomPaint(
                      painter: PartyBottlePainter(
                        isSpinning: isSpinning,
                        isLanded: !isSpinning && highlightedPlayerIndex != null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlayerNode({
    required BuildContext context,
    required Player player,
    required int index,
    required double center,
    required double ringRadius,
    required double avatarSize,
    required double nodeWidth,
  }) {
    final angle = BottleSpinMath.playerAngleForIndex(index, players.length);
    final cx = center + ringRadius * math.sin(angle);
    final cy = center - ringRadius * math.cos(angle);
    final isWinner = !isSpinning && highlightedPlayerIndex == index;
    final isSwept = isSpinning && sweptPlayerIndex == index;

    return Positioned(
      left: cx - nodeWidth / 2,
      top: cy - avatarSize / 2,
      width: nodeWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedScale(
            scale: isWinner ? 1.15 : (isSwept ? 1.06 : 1.0),
            duration: const Duration(milliseconds: 160),
            child: PlayerAvatar(
              key: Key('spinner-player-${player.id}'),
              nickname: player.nickname,
              avatarIndex: player.avatarIndex,
              size: avatarSize,
              highlighted: isWinner || isSwept,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: isWinner
                  ? AppColors.lime
                  : AppColors.midnightDeep.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: isWinner
                    ? AppColors.lime
                    : AppColors.outlineDark.withValues(alpha: 0.9),
              ),
            ),
            child: Text(
              player.nickname,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: isWinner ? AppColors.midnight : AppColors.warmCream,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabletopPainter extends CustomPainter {
  const _TabletopPainter({
    required this.ringRadius,
    required this.playerCount,
    required this.activeSectorIndex,
    required this.isLanded,
  });

  final double ringRadius;
  final int playerCount;
  final int? activeSectorIndex;
  final bool isLanded;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = ringRadius + 10;
    final innerR = ringRadius * 0.62;

    // Outer recessed midnight tabletop disc.
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.surfacePurpleHigh.withValues(alpha: 0.85),
            AppColors.midnightDeep.withValues(alpha: 0.95),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: outerR)),
    );

    // Highlighted wedge for the swept/chosen player sector.
    if (activeSectorIndex != null && playerCount > 0) {
      final sweep = fullCircleRadians / playerCount;
      // Convert 12-o'clock clockwise angle to Flutter Canvas angle (3-o'clock = 0).
      final centerCanvasAngle =
          -math.pi / 2 +
          BottleSpinMath.playerAngleForIndex(activeSectorIndex!, playerCount);
      final wedgeRect = Rect.fromCircle(center: center, radius: outerR);
      final wedgeColor = isLanded ? AppColors.lime : AppColors.electricPurple;
      canvas.drawArc(
        wedgeRect,
        centerCanvasAngle - sweep / 2,
        sweep,
        true,
        Paint()
          ..shader = RadialGradient(
            colors: [
              wedgeColor.withValues(alpha: isLanded ? 0.28 : 0.16),
              wedgeColor.withValues(alpha: 0.02),
            ],
          ).createShader(wedgeRect),
      );
    }

    // Concentric rings.
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = AppColors.outlineBright.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..color = AppColors.outlineDark.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Subtle radial spoke guides toward each player seat.
    final spokePaint = Paint()
      ..color = AppColors.outlineDark.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (var i = 0; i < playerCount; i++) {
      final angle = BottleSpinMath.playerAngleForIndex(i, playerCount);
      final p1 = Offset(
        center.dx + (innerR * 0.55) * math.sin(angle),
        center.dy - (innerR * 0.55) * math.cos(angle),
      );
      final p2 = Offset(
        center.dx + (outerR - 6) * math.sin(angle),
        center.dy - (outerR - 6) * math.cos(angle),
      );
      canvas.drawLine(p1, p2, spokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TabletopPainter oldDelegate) =>
      oldDelegate.ringRadius != ringRadius ||
      oldDelegate.playerCount != playerCount ||
      oldDelegate.activeSectorIndex != activeSectorIndex ||
      oldDelegate.isLanded != isLanded;
}
