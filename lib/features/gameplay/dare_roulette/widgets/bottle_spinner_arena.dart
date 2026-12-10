import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../domain/games/bottle_spin_math.dart';
import '../../../../domain/models/player.dart';
import '../bottle_spin_physics.dart';
import 'bottle_painter.dart';

/// Atmospheric late-night circular party table featuring a lacquered dark
/// espresso-walnut wood surface, brushed brass outer marquee rail with 24 warm
/// pin bulbs, an inlaid slate center coaster, sweeping & locked volumetric
/// spotlight cones, seated mascot player pods (3–8 players), and the world-lit
/// realistic glass bottle centered on the table.
///
/// Tapping or flicking the center bottle delegates to [onTapBottle]; this widget
/// never runs randomness or alters the engine's chosen target angle.
class BottleSpinnerArena extends StatelessWidget {
  const BottleSpinnerArena({
    super.key,
    required this.players,
    required this.bottleAngle,
    required this.isSpinning,
    required this.highlightedPlayerIndex,
    this.sweptPlayerIndex,
    this.onTapBottle,
    this.telemetry = BottleSpinTelemetry.resting,
    this.categoryAccent = AppColors.coral,
    this.hostPlayerId,
  });

  final List<Player> players;

  /// Current clockwise rotation in radians (`0` = 12 o'clock).
  final double bottleAngle;
  final bool isSpinning;

  /// Index of the chosen player after landing (strong spotlight lock).
  final int? highlightedPlayerIndex;

  /// Index of the sector currently swept by the bottle tip during a spin.
  final int? sweptPlayerIndex;

  /// Optional tap or horizontal flick callback on the center glass bottle.
  final VoidCallback? onTapBottle;

  /// Purely visual speed/wobble telemetry sampled from the spin curve.
  final BottleSpinTelemetry telemetry;

  /// Subtle active dare-category glow accent echoed in ambient lighting.
  final Color categoryAccent;

  /// Optional player id shown with a subtle host crown dot on the avatar pod.
  final String? hostPlayerId;

  @override
  Widget build(BuildContext context) {
    final isLanded = !isSpinning && highlightedPlayerIndex != null;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 348.0;
        final arenaSize = maxWidth.clamp(284.0, 396.0);
        final center = arenaSize / 2;
        final dense = players.length >= 7;
        final avatarSize = dense ? 42.0 : 52.0;
        final nodeWidth = dense ? 74.0 : 88.0;
        // Seat centers trace the outer carved rim so the glass bottle gets a
        // wide, uncluttered lacquered wood stage in the center.
        final ringRadius = (arenaSize / 2) - (nodeWidth * 0.50);
        final bottleHeight = (ringRadius * 1.28).clamp(124.0, 178.0);
        final bottleBoxWidth = bottleHeight * 0.54;
        final tableGlowColor = isLanded ? AppColors.lime : categoryAccent;

        return Center(
          child: Padding(
            // Extra bottom breathing room for the 6-o'clock player's name pill.
            padding: const EdgeInsets.only(top: 6, bottom: 18),
            child: SizedBox(
              key: const Key('bottle-spinner-arena'),
              width: arenaSize,
              height: arenaSize,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Soft moody under-table club aura + ambient drop depth.
                  Center(
                    child: Container(
                      width: (ringRadius + 24) * 2,
                      height: (ringRadius + 24) * 2,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.72),
                            blurRadius: 34,
                            offset: const Offset(0, 18),
                            spreadRadius: 4,
                          ),
                          BoxShadow(
                            color: tableGlowColor.withValues(
                              alpha: isLanded ? 0.34 : 0.24,
                            ),
                            blurRadius: isLanded ? 48 : 38,
                            spreadRadius: isLanded ? 4 : 1,
                          ),
                          BoxShadow(
                            color: AppColors.flaskMagenta.withValues(
                              alpha: 0.16,
                            ),
                            blurRadius: 56,
                            offset: const Offset(0, -8),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Lacquered dark walnut table, antique brass bezel, coaster
                  // inlay, pin bulbs, atmospheric bokeh & volumetric beam.
                  Positioned.fill(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(
                        isLanded
                            ? 'land-pulse-$highlightedPlayerIndex'
                            : 'idle',
                      ),
                      tween: Tween(
                        begin: (isLanded && !reducedMotion) ? 0.0 : 1.0,
                        end: 1.0,
                      ),
                      duration: const Duration(milliseconds: 520),
                      curve: Curves.easeOutCubic,
                      builder: (context, landPulse, _) => CustomPaint(
                        painter: _PartyTablePainter(
                          ringRadius: ringRadius,
                          playerCount: players.length,
                          bottleAngle: bottleAngle,
                          activeSectorIndex: isSpinning
                              ? sweptPlayerIndex
                              : highlightedPlayerIndex,
                          isSpinning: isSpinning,
                          isLanded: isLanded,
                          spinVelocity: telemetry.normalizedSpeed,
                          landPulse: isLanded ? landPulse : 0.0,
                          accentColor: categoryAccent,
                        ),
                      ),
                    ),
                  ),

                  // Seated player pods orbiting evenly around the outer rail.
                  for (final (index, player) in players.indexed)
                    _buildPlayerNode(
                      context: context,
                      player: player,
                      index: index,
                      center: center,
                      ringRadius: ringRadius,
                      avatarSize: avatarSize,
                      nodeWidth: nodeWidth,
                      anyWinner: isLanded,
                    ),

                  // Center world-lit dark-emerald glass bottle (tap or flick).
                  Positioned(
                    left: center - bottleBoxWidth / 2,
                    top: center - bottleHeight / 2,
                    width: bottleBoxWidth,
                    height: bottleHeight,
                    child: Semantics(
                      button: onTapBottle != null,
                      label: 'Spin the bottle',
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: onTapBottle,
                        onHorizontalDragEnd: onTapBottle == null
                            ? null
                            : (details) {
                                if (details.velocity.pixelsPerSecond.dx.abs() >=
                                    160) {
                                  onTapBottle!();
                                }
                              },
                        child: Transform.translate(
                          offset: telemetry.wobbleOffset,
                          child: Transform.scale(
                            scaleX: telemetry.wobbleScaleX,
                            scaleY: 1.0,
                            child: RepaintBoundary(
                              child: Transform.rotate(
                                key: const Key('bottle-transform'),
                                angle: bottleAngle,
                                child: CustomPaint(
                                  painter: PartyBottlePainter(
                                    isSpinning: isSpinning,
                                    isLanded: isLanded,
                                    bottleAngle: bottleAngle,
                                    spinVelocity: telemetry.normalizedSpeed,
                                    accentGlow: categoryAccent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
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
    required bool anyWinner,
  }) {
    final angle = BottleSpinMath.playerAngleForIndex(index, players.length);
    final cx = center + ringRadius * math.sin(angle);
    final cy = center - ringRadius * math.cos(angle);
    final isWinner = !isSpinning && highlightedPlayerIndex == index;
    final isSwept = isSpinning && sweptPlayerIndex == index;
    final isHost = hostPlayerId != null && hostPlayerId == player.id;
    final dimmed = anyWinner && !isWinner;
    final motion = AppMotion.effectiveDuration(context, AppMotion.fast);

    return Positioned(
      left: cx - nodeWidth / 2,
      top: cy - avatarSize / 2,
      width: nodeWidth,
      child: AnimatedOpacity(
        duration: motion,
        opacity: dimmed ? 0.40 : 1.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isWinner ? 1.19 : (isSwept ? 1.09 : 1.0),
              duration: motion,
              curve: AppMotion.arcadeBounce,
              child: Container(
                padding: EdgeInsets.all(isWinner ? 3.0 : 2.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isWinner
                      ? AppColors.lime.withValues(alpha: 0.25)
                      : const Color(0xCC120A18),
                  border: Border.all(
                    color: isWinner
                        ? AppColors.lime
                        : isSwept
                        ? AppColors.coral
                        : const Color(0x80C8A464),
                    width: isWinner ? 2.4 : (isSwept ? 1.9 : 1.25),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.65),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                    if (isWinner)
                      BoxShadow(
                        color: AppColors.lime.withValues(alpha: 0.62),
                        blurRadius: 18,
                        spreadRadius: 1,
                      )
                    else if (isSwept)
                      BoxShadow(
                        color: AppColors.coral.withValues(alpha: 0.52),
                        blurRadius: 14,
                      ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PlayerAvatar(
                      key: Key('spinner-player-${player.id}'),
                      nickname: player.nickname,
                      avatarIndex: player.avatarIndex,
                      size: avatarSize,
                      highlighted: isWinner || isSwept,
                    ),
                    if (isHost && !isWinner)
                      Positioned(
                        right: -3,
                        top: -4,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7C278),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.obsidian,
                              width: 1.4,
                            ),
                          ),
                          child: const Icon(
                            Icons.star_rounded,
                            size: 10,
                            color: AppColors.obsidian,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 3.5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.2),
              decoration: BoxDecoration(
                color: isWinner
                    ? AppColors.lime
                    : isSwept
                    ? const Color(0xF02B1322)
                    : const Color(0xEC140B1B),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: isWinner
                      ? AppColors.obsidian
                      : isSwept
                      ? AppColors.coral
                      : const Color(0x6BD4AE6A),
                  width: isWinner || isSwept ? 1.5 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.55),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                  if (isWinner)
                    BoxShadow(
                      color: AppColors.lime.withValues(alpha: 0.55),
                      blurRadius: 14,
                    ),
                ],
              ),
              child: Text(
                player.nickname,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: players.length >= 7 ? 10.4 : 11.4,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                  color: isWinner ? AppColors.obsidian : AppColors.warmCream,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PartyTablePainter extends CustomPainter {
  const _PartyTablePainter({
    required this.ringRadius,
    required this.playerCount,
    required this.bottleAngle,
    required this.activeSectorIndex,
    required this.isSpinning,
    required this.isLanded,
    required this.spinVelocity,
    required this.landPulse,
    required this.accentColor,
  });

  final double ringRadius;
  final int playerCount;
  final double bottleAngle;
  final int? activeSectorIndex;
  final bool isSpinning;
  final bool isLanded;
  final double spinVelocity;
  final double landPulse;
  final Color accentColor;

  static const Color _brassBright = Color(0xFFF0D49A);
  static const Color _brassMid = Color(0xFFC09853);
  static const Color _brassDark = Color(0xFF5D4420);

  // Subtle ambient warm floating bokeh specks framing the circular cocktail table.
  static const List<(double angle, double radiusMult, double r, double alpha)>
  _bokehMotes = [
    (-2.55, 1.18, 3.0, 0.36),
    (-1.92, 1.22, 2.0, 0.28),
    (-0.78, 1.20, 3.4, 0.34),
    (-0.22, 1.17, 1.8, 0.30),
    (0.54, 1.22, 2.8, 0.28),
    (1.24, 1.19, 2.1, 0.24),
    (2.15, 1.21, 3.2, 0.32),
    (2.74, 1.16, 1.9, 0.26),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rimOuterR = ringRadius + 18;
    final channelR = ringRadius + 8.5;
    final woodR = ringRadius - 1.5;
    final coasterOuterR = woodR * 0.43;
    final coasterInnerR = woodR * 0.355;

    // 1. Subtle floating warm party bokeh specks hovering beyond the rail.
    for (var i = 0; i < _bokehMotes.length; i++) {
      final (a, rm, r, alpha) = _bokehMotes[i];
      final pos = Offset(
        center.dx + (rimOuterR * rm * 0.96) * math.cos(a),
        center.dy + (rimOuterR * rm * 0.96) * math.sin(a),
      );
      final tint = isLanded && i.isEven
          ? AppColors.lime
          : (i.isEven ? const Color(0xFFFFC982) : accentColor);
      canvas.drawCircle(
        pos,
        r * 2.2,
        Paint()
          ..color = tint.withValues(alpha: alpha * 0.36)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
        pos,
        r * 0.65,
        Paint()..color = tint.withValues(alpha: alpha),
      );
    }

    // 2. Sculpted dark espresso-mahogany padded bumper rail with warm brass edge.
    final rimRect = Rect.fromCircle(center: center, radius: rimOuterR);
    canvas.drawCircle(
      center,
      rimOuterR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF4D2E2A),
            Color(0xFF2B171D),
            Color(0xFF160B12),
            Color(0xFF0C060A),
          ],
          stops: [0.0, 0.36, 0.72, 1.0],
        ).createShader(rimRect),
    );
    // Outer antique-brass hairline molding catching top-left lamp sheen.
    canvas.drawCircle(
      center,
      rimOuterR - 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isLanded
              ? [
                  AppColors.lime,
                  _brassBright,
                  AppColors.lime.withValues(alpha: 0.78),
                  _brassDark,
                ]
              : [
                  _brassBright.withValues(alpha: 0.88),
                  _brassMid.withValues(alpha: 0.56),
                  accentColor.withValues(alpha: 0.44),
                  _brassDark.withValues(alpha: 0.82),
                ],
        ).createShader(rimRect),
    );

    // Dark recessed light-channel gutter inside the bumper rail.
    canvas.drawCircle(
      center,
      channelR + 4.5,
      Paint()..color = const Color(0xFF10070E),
    );

    // 3. Rich lacquered dark espresso-walnut circular wood tabletop surface.
    final woodRect = Rect.fromCircle(center: center, radius: woodR);
    final woodClip = Path()..addOval(woodRect);
    canvas.save();
    canvas.clipPath(woodClip);

    // Base overhead pendant lamp glow radiating gently from upper-left center.
    canvas.drawCircle(
      center,
      woodR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.22, -0.26),
          radius: 1.08,
          colors: [
            Color(0xFF533329), // Warm espresso walnut lit directly beneath lamp
            Color(0xFF39211E), // Rich roasted mahogany mid-tone
            Color(0xFF241319), // Deep club plum-walnut transition
            Color(0xFF140A11), // Moody vignette perimeter
          ],
          stops: [0.0, 0.38, 0.74, 1.0],
        ).createShader(woodRect),
    );

    // Subtle joined hardwood plank variations & fine organic wood grain rings.
    _paintWalnutWoodGrain(canvas, center, woodR);

    // Glossy overhead circular varnish reflection kissing the top-left table.
    final sheenRect = Rect.fromCenter(
      center: Offset(center.dx - woodR * 0.14, center.dy - woodR * 0.34),
      width: woodR * 1.48,
      height: woodR * 0.92,
    );
    canvas.drawOval(
      sheenRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE5C2).withValues(alpha: 0.11),
            const Color(0xFFFFD09E).withValues(alpha: 0.03),
            Colors.transparent,
          ],
        ).createShader(sheenRect),
    );

    // Subtle neon ambient bounce washing delicately against the lower table edge.
    canvas.drawCircle(
      center,
      woodR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.32, 0.55),
          radius: 0.92,
          colors: [
            accentColor.withValues(alpha: isLanded ? 0.08 : 0.14),
            Colors.transparent,
          ],
        ).createShader(woodRect),
    );

    // 4. Subtle inlaid brass player sector dividers & outer compass ring.
    final halfSweep = playerCount > 0 ? math.pi / playerCount : 0.0;
    final spokePaint = Paint()
      ..color = _brassMid.withValues(alpha: 0.16)
      ..strokeWidth = 0.9;
    for (var i = 0; i < playerCount; i++) {
      final a = BottleSpinMath.playerAngleForIndex(i, playerCount) + halfSweep;
      canvas.drawLine(
        Offset(
          center.dx + (coasterOuterR + 4) * math.sin(a),
          center.dy - (coasterOuterR + 4) * math.cos(a),
        ),
        Offset(
          center.dx + (woodR - 4) * math.sin(a),
          center.dy - (woodR - 4) * math.cos(a),
        ),
        spokePaint,
      );
    }

    // Delicate double brass inlay pinstripe circling near the outer tabletop.
    canvas.drawCircle(
      center,
      woodR - 14,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..color = _brassMid.withValues(alpha: 0.22),
    );

    // 5. Continuous volumetric spotlight cone tracking spin OR locking winner.
    if (isSpinning || isLanded) {
      final coneSweep = playerCount > 0
          ? (fullCircleRadians / playerCount).clamp(0.52, 1.05)
          : 0.78;
      final tipAngle = isLanded && activeSectorIndex != null
          ? -math.pi / 2 +
                BottleSpinMath.playerAngleForIndex(
                  activeSectorIndex!,
                  playerCount,
                )
          : -math.pi / 2 + bottleAngle;
      final beamColor = isLanded ? AppColors.lime : AppColors.coral;

      // Broad warm volumetric glow fan radiating from the spinning coaster.
      canvas.drawArc(
        woodRect,
        tipAngle - coneSweep * 0.56,
        coneSweep * 1.12,
        true,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = RadialGradient(
            colors: [
              beamColor.withValues(
                alpha: isLanded ? 0.38 : (0.18 + spinVelocity * 0.12),
              ),
              beamColor.withValues(alpha: isLanded ? 0.22 : 0.10),
              beamColor.withValues(alpha: isLanded ? 0.08 : 0.02),
            ],
            stops: const [0.0, 0.62, 1.0],
          ).createShader(woodRect),
      );

      // Tight intense inner core shaft illuminating the direct bottle axis.
      if (isLanded) {
        canvas.drawArc(
          woodRect,
          tipAngle - coneSweep * 0.24,
          coneSweep * 0.48,
          true,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = RadialGradient(
              colors: [
                AppColors.warmCream.withValues(alpha: 0.34),
                AppColors.lime.withValues(alpha: 0.22),
                Colors.transparent,
              ],
            ).createShader(woodRect),
        );
      }

      // Illuminated rim flare arc kissing the winning/swept seat edge.
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: woodR - 2.2),
        tipAngle - coneSweep * 0.46,
        coneSweep * 0.92,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isLanded ? 4.4 : 2.6
          ..strokeCap = StrokeCap.round
          ..color = beamColor.withValues(alpha: isLanded ? 0.95 : 0.72),
      );
    }

    // 6. Expanding shockwave ring burst radiating across wood right on landing.
    if (isLanded && landPulse > 0.0 && landPulse < 1.0) {
      final fade = (1.0 - landPulse) * (1.0 - landPulse);
      final rippleR = coasterInnerR + (woodR - coasterInnerR) * landPulse;
      canvas.drawCircle(
        center,
        rippleR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2 * (1.0 - landPulse * 0.6)
          ..color = AppColors.lime.withValues(alpha: 0.62 * fade),
      );
    }

    // 7. Inlaid antique-brass & dark charcoal-slate central spinning coaster.
    _paintCenterCoaster(canvas, center, coasterOuterR, coasterInnerR);

    // 8. Realistic recessed crevice shadow cast inward by the raised table rail.
    canvas.drawCircle(
      center,
      woodR + 4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9)
        ..color = Colors.black.withValues(alpha: 0.68),
    );

    canvas.restore();

    // Inner gleaming antique-brass bevel lip separating wood from bulb gutter.
    canvas.drawCircle(
      center,
      woodR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isLanded
              ? [AppColors.lime, _brassBright, AppColors.lime]
              : [_brassBright, _brassDark, _brassMid, _brassBright],
        ).createShader(woodRect),
    );

    // 9. Per-player inlaid brass rim index jewels (plus crisp Neon Lime chevron
    //    pointing straight at the chosen player once the bottle stops).
    for (var i = 0; i < playerCount; i++) {
      final a = BottleSpinMath.playerAngleForIndex(i, playerCount);
      final isChosen = isLanded && activeSectorIndex == i;
      final isSwept = isSpinning && activeSectorIndex == i;
      final dir = Offset(math.sin(a), -math.cos(a));
      final pipPos = center + dir * (woodR - 14);

      if (isChosen) {
        final tip = center + dir * (woodR - 2.0);
        final perp = Offset(math.cos(a), math.sin(a));
        final base = center + dir * (woodR - 14.5);
        final chevron = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(base.dx + perp.dx * 7.2, base.dy + perp.dy * 7.2)
          ..lineTo((base + dir * 3.0).dx, (base + dir * 3.0).dy)
          ..lineTo(base.dx - perp.dx * 7.2, base.dy - perp.dy * 7.2)
          ..close();
        canvas.drawPath(
          chevron,
          Paint()
            ..color = AppColors.lime.withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        canvas.drawPath(chevron, Paint()..color = AppColors.lime);
      } else {
        canvas.drawCircle(
          pipPos,
          isSwept ? 4.2 : 2.6,
          Paint()
            ..color = isSwept
                ? AppColors.coral
                : _brassBright.withValues(alpha: 0.48),
        );
      }
    }

    // 10. Twenty-four warm glowing marquee pin lights inside the brass gutter.
    const bulbCount = 24;
    final tipCanvas = -math.pi / 2 + bottleAngle;
    for (var i = 0; i < bulbCount; i++) {
      final a = -math.pi / 2 + (i * fullCircleRadians / bulbCount);
      final delta = math
          .atan2(math.sin(a - tipCanvas), math.cos(a - tipCanvas))
          .abs();
      final proximity = (1.0 - delta / (isLanded ? 0.58 : 0.72)).clamp(
        0.0,
        1.0,
      );
      final pos = Offset(
        center.dx + channelR * math.cos(a),
        center.dy + channelR * math.sin(a),
      );
      final baseColor = i.isEven
          ? const Color(0xFFFFCF86) // Warm amber tungsten bulb
          : accentColor;
      final litColor = Color.lerp(baseColor, AppColors.lime, proximity)!;

      if (proximity > 0.12) {
        canvas.drawCircle(
          pos,
          4.4 + proximity * 3.4,
          Paint()
            ..color = litColor.withValues(alpha: 0.42 * proximity)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
        );
      } else {
        canvas.drawCircle(
          pos,
          3.4,
          Paint()..color = baseColor.withValues(alpha: 0.16),
        );
      }
      canvas.drawCircle(
        pos,
        1.75 + proximity * 1.35,
        Paint()..color = litColor.withValues(alpha: 0.54 + proximity * 0.46),
      );
      if (proximity > 0.55) {
        canvas.drawCircle(pos, 1.0, Paint()..color = Colors.white);
      }
    }
  }

  void _paintWalnutWoodGrain(Canvas canvas, Offset center, double radius) {
    // 7 vertical subtle hardwood veneer strips with gentle luminance offsets.
    const planks = 7;
    final plankW = (radius * 2) / planks;
    const tones = [0.028, -0.022, 0.018, -0.015, 0.026, -0.024, 0.016];
    for (var i = 0; i < planks; i++) {
      final x = center.dx - radius + i * plankW;
      final t = tones[i];
      canvas.drawRect(
        Rect.fromLTWH(x, center.dy - radius, plankW, radius * 2),
        Paint()
          ..color = (t > 0 ? const Color(0xFFFFCFA0) : Colors.black).withValues(
            alpha: t.abs(),
          ),
      );
      if (i > 0) {
        canvas.drawLine(
          Offset(x, center.dy - radius),
          Offset(x, center.dy + radius),
          Paint()
            ..color = Colors.black.withValues(alpha: 0.24)
            ..strokeWidth = 0.9,
        );
      }
    }

    // Fine organic cathedral grain strokes flowing vertically across planks.
    final darkGrain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05
      ..color = const Color(0xFF0A0407).withValues(alpha: 0.21);
    final warmGrain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75
      ..color = const Color(0xFFD8A074).withValues(alpha: 0.065);

    const lines = 28;
    for (var i = 0; i < lines; i++) {
      final frac = -1.0 + (2.0 * i / (lines - 1));
      final baseX = center.dx + frac * radius * 0.96;
      final sway = math.sin(i * 1.45) * 9.5;
      final p = Path()
        ..moveTo(baseX - sway * 0.35, center.dy - radius)
        ..cubicTo(
          baseX + sway,
          center.dy - radius * 0.32,
          baseX - sway * 0.85,
          center.dy + radius * 0.34,
          baseX + sway * 0.3,
          center.dy + radius,
        );
      canvas.drawPath(p, i % 3 == 0 ? warmGrain : darkGrain);
    }

    // Faint concentric brushed lacquer polish rings from turntable use.
    final polishPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0xFFFFE1BC).withValues(alpha: 0.045);
    for (final factor in [0.56, 0.69, 0.82]) {
      canvas.drawCircle(center, radius * factor, polishPaint);
    }
  }

  void _paintCenterCoaster(
    Canvas canvas,
    Offset center,
    double outerR,
    double innerR,
  ) {
    final outerRect = Rect.fromCircle(center: center, radius: outerR);

    // Subtle inlaid bevel shadow framing the coaster recess.
    canvas.drawCircle(
      center,
      outerR + 2.2,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.44)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Smoked charcoal-bronze etched brass track ring.
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF281A22), Color(0xFF1A1017), Color(0xFF120A11)],
        ).createShader(outerRect),
    );
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isLanded
              ? [AppColors.lime.withValues(alpha: 0.88), _brassMid]
              : [_brassBright.withValues(alpha: 0.76), _brassDark, _brassMid],
        ).createShader(outerRect),
    );

    // Forty-eight fine etched compass tick marks etched inside the brass track.
    const ticks = 48;
    for (var i = 0; i < ticks; i++) {
      final a = i * fullCircleRadians / ticks;
      final major = i % 4 == 0;
      final r0 = major ? innerR + 1.8 : innerR + 3.8;
      final r1 = outerR - 2.4;
      canvas.drawLine(
        Offset(center.dx + r0 * math.cos(a), center.dy + r0 * math.sin(a)),
        Offset(center.dx + r1 * math.cos(a), center.dy + r1 * math.sin(a)),
        Paint()
          ..strokeWidth = major ? 1.1 : 0.65
          ..color = (major ? _brassBright : _brassMid).withValues(
            alpha: major ? 0.52 : 0.25,
          ),
      );
    }

    // Inner matte smoked-obsidian pivot pad beneath the bottle waist.
    final innerRect = Rect.fromCircle(center: center, radius: innerR);
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.2, -0.2),
          colors: [
            isLanded ? const Color(0xFF2B3522) : const Color(0xFF2A1C24),
            const Color(0xFF170F16),
            const Color(0xFF0E080E),
          ],
          stops: const [0.0, 0.68, 1.0],
        ).createShader(innerRect),
    );
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = _brassMid.withValues(alpha: 0.42),
    );

    // Subtle brass center pin glint right beneath the bottle center of mass.
    canvas.drawCircle(
      center,
      4.5,
      Paint()
        ..color = (isLanded ? AppColors.lime : _brassBright).withValues(
          alpha: 0.26,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _PartyTablePainter oldDelegate) =>
      oldDelegate.ringRadius != ringRadius ||
      oldDelegate.playerCount != playerCount ||
      oldDelegate.bottleAngle != bottleAngle ||
      oldDelegate.activeSectorIndex != activeSectorIndex ||
      oldDelegate.isSpinning != isSpinning ||
      oldDelegate.isLanded != isLanded ||
      oldDelegate.spinVelocity != spinVelocity ||
      oldDelegate.landPulse != landPulse ||
      oldDelegate.accentColor != accentColor;
}
