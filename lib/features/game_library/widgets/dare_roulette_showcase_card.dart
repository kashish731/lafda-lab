import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/app_feedback_scope.dart';
import '../../../core/assets/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/player_avatar.dart';
import '../../../core/widgets/sticker_stamp.dart';
import '../../../core/widgets/tactile_press.dart';
import '../../../domain/models/game_definition.dart';
import '../../gameplay/dare_roulette/widgets/bottle_painter.dart';

/// Bespoke tabletop spin-pit discovery showcase for *Dare Roulette*.
///
/// Built around an asymmetric circular roulette disc displaying the realistic
/// emerald-glass [PartyBottlePainter], warm rooftop bulb lighting, miniature
/// mystery dare cards, orbiting player stickers, and a 4-heat intensity strip.
class DareRouletteShowcaseCard extends StatefulWidget {
  const DareRouletteShowcaseCard({
    super.key,
    required this.game,
    required this.selected,
    required this.onSelect,
    required this.onPreview,
    required this.onPlay,
  });

  final GameDefinition game;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onPreview;
  final VoidCallback onPlay;

  @override
  State<DareRouletteShowcaseCard> createState() =>
      _DareRouletteShowcaseCardState();
}

class _DareRouletteShowcaseCardState extends State<DareRouletteShowcaseCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = widget.selected;
    final radius = BorderRadius.circular(28);
    final standard = AppMotion.effectiveDuration(context, AppMotion.standard);
    final bottleAngle = (selected || _hovered) ? 0.88 : 0.56;

    return Semantics(
      selected: selected,
      label: '${widget.game.title}. ${widget.game.tagline}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: TactilePress(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: AnimatedContainer(
              key: const Key('library-card-dareRoulette'),
              duration: standard,
              curve: AppMotion.standardCurve,
              decoration: BoxDecoration(
                borderRadius: radius,
                color: const Color(0xFF230B1F),
                border: Border.all(
                  color: selected
                      ? AppColors.coral
                      : AppColors.coral.withValues(
                          alpha: _hovered ? 0.8 : 0.45,
                        ),
                  width: selected ? 2.5 : 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: selected
                        ? AppColors.coralLedge
                        : const Color(0xFF0A0510),
                    offset: Offset(0, selected ? 5.5 : 4),
                    blurRadius: 0,
                  ),
                  AppShadows.neonGlow(
                    AppColors.coral,
                    alpha: selected ? 0.38 : (_hovered ? 0.24 : 0.14),
                    blur: selected ? 30 : 18,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25.5),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      AppFeedbackScope.maybeRead(context)?.playSelect();
                      widget.onSelect();
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Theatrical circular spin-pit turntable header.
                        SizedBox(
                          height: 214,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: Alignment(0.45, -0.05),
                                    radius: 1.05,
                                    colors: [
                                      Color(0xFF6B1A3B),
                                      Color(0xFF2F0C24),
                                      Color(0xFF170718),
                                    ],
                                  ),
                                ),
                              ),
                              Opacity(
                                opacity: 0.48,
                                child: Image.asset(
                                  AppAssets.bgDarePit,
                                  fit: BoxFit.cover,
                                  alignment: Alignment.topCenter,
                                  filterQuality: FilterQuality.medium,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                              // Overhead festival bulb garland & dramatic spotlight.
                              const RepaintBoundary(
                                child: CustomPaint(
                                  painter: _ClubLightGarlandPainter(),
                                ),
                              ),
                              // Right-anchored circular turntable + real glass bottle.
                              Positioned(
                                right: -16,
                                top: 14,
                                child: ExcludeSemantics(
                                  child: _MiniBottleTurntable(
                                    size: 194,
                                    angle: bottleAngle,
                                    selected: selected,
                                  ),
                                ),
                              ),
                              // Soft plum veil guarding left editorial label stack.
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Color(0xE618071A),
                                      Color(0xB8210A21),
                                      Color(0x00210A21),
                                    ],
                                    stops: [0.0, 0.42, 0.72],
                                  ),
                                ),
                              ),
                              // Bottom transition shadow merging into card body.
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Color(0xEE1F0A1D),
                                    ],
                                    stops: [0.68, 1.0],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.md + 2,
                                  AppSpacing.md,
                                  AppSpacing.md,
                                  AppSpacing.md,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Flexible(
                                          child: StickerStamp(
                                            label: 'SPIN & FATE',
                                            backgroundColor:
                                                AppColors.warmCream,
                                            fontSize: 9.8,
                                            angle: -0.04,
                                          ),
                                        ),
                                        if (selected) ...[
                                          const SizedBox(width: 8),
                                          _SelectedChip(
                                            label: 'SELECTED',
                                            color: AppColors.coral,
                                          ),
                                        ],
                                      ],
                                    ),
                                    const Spacer(),
                                    FractionallySizedBox(
                                      widthFactor: 0.58,
                                      alignment: Alignment.centerLeft,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: const BoxDecoration(
                                                  color: AppColors.warmAmber,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              Flexible(
                                                child: Text(
                                                  'TABLETOP ARENA',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        fontSize: 9.5,
                                                        letterSpacing: 1.0,
                                                        color:
                                                            AppColors.warmAmber,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            widget.game.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme
                                                .textTheme
                                                .headlineMedium
                                                ?.copyWith(
                                                  fontSize: 27,
                                                  height: 1.02,
                                                  color: AppColors.white,
                                                  shadows: AppShadows
                                                      .displayTextDepth,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        // 2. Suspense copy + 4-heat temperature spectrum strip.
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF1F0A1D), Color(0xFF160717)],
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md + 2,
                            AppSpacing.xs,
                            AppSpacing.md + 2,
                            AppSpacing.md + 2,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'One spin picks the target. Three face-down '
                                'mystery cards seal their fate — accept, '
                                'reroll once, or skip with zero drama.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.warmCream.withValues(
                                    alpha: 0.88,
                                  ),
                                  height: 1.38,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md - 2),
                              const _HeatSpectrumStrip(),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${widget.game.minPlayers}–${widget.game.maxPlayers} '
                                      'players · 1 reroll · Free skip',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            fontSize: 11.4,
                                            color: AppColors.mutedCream,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _MiniGhostButton(
                                    key: const Key(
                                      'library-preview-dareRoulette',
                                    ),
                                    label: 'Peek',
                                    accent: AppColors.warmAmber,
                                    onTap: widget.onPreview,
                                  ),
                                  const SizedBox(width: 8),
                                  _MiniLaunchPill(
                                    key: const Key('library-play-dareRoulette'),
                                    label: 'SPIN',
                                    colors: AppGradients.coralButtonColors,
                                    foreground: AppColors.obsidian,
                                    glow: AppColors.coral,
                                    onTap: widget.onPlay,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniBottleTurntable extends StatelessWidget {
  const _MiniBottleTurntable({
    required this.size,
    required this.angle,
    required this.selected,
  });

  final double size;
  final double angle;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final radius = size / 2;
    const seatIndices = [1, 6, 7];
    const seatAngles = [-0.62, 0.92, 2.38];

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _TurntableRingPainter(selected: selected),
          ),
          // Flanking miniature tilted mystery fate cards tucked on the pit.
          Positioned(
            left: 16,
            bottom: 30,
            child: Transform.rotate(
              angle: -0.34,
              child: const _MiniMysteryBack(accent: AppColors.electricPurple),
            ),
          ),
          Positioned(
            right: 22,
            bottom: 22,
            child: Transform.rotate(
              angle: 0.30,
              child: const _MiniMysteryBack(accent: AppColors.flaskMagenta),
            ),
          ),
          // Orbiting player stickers seated around the rim.
          for (var i = 0; i < seatIndices.length; i++)
            Positioned(
              left: radius + math.cos(seatAngles[i]) * (radius * 0.74) - 14,
              top: radius + math.sin(seatAngles[i]) * (radius * 0.74) - 14,
              child: PlayerAvatar(
                nickname: playerAvatarNames[seatIndices[i]],
                avatarIndex: seatIndices[i],
                size: 28,
                highlighted: i == 0 && selected,
              ),
            ),
          // Realistic translucent dark-emerald glass Truth-or-Dare bottle.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.56, end: angle),
            duration: AppMotion.effectiveDuration(
              context,
              const Duration(milliseconds: 420),
            ),
            curve: AppMotion.arcadeBounce,
            builder: (_, value, child) =>
                Transform.rotate(angle: value, child: child),
            child: SizedBox(
              width: 44,
              height: size * 0.63,
              child: CustomPaint(
                painter: PartyBottlePainter(isLanded: selected),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMysteryBack extends StatelessWidget {
  const _MiniMysteryBack({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 38,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, const Color(0xFF28124D)],
        ),
        border: Border.all(
          color: AppColors.warmCream.withValues(alpha: 0.75),
          width: 1.2,
        ),
        boxShadow: [AppShadows.stickerDrop],
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.auto_awesome_rounded,
        size: 13,
        color: AppColors.lime,
      ),
    );
  }
}

class _TurntableRingPainter extends CustomPainter {
  const _TurntableRingPainter({required this.selected});

  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.46;

    // Outer table felt glow & radial dark velvet pit.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF441634), Color(0xFF220A1E), Color(0xFF130613)],
          stops: [0.0, 0.62, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Highlighted warm spotlight slice aimed toward the upper-right bottle tip.
    final wedge = Path()
      ..moveTo(c.dx, c.dy)
      ..arcTo(Rect.fromCircle(center: c, radius: r * 0.94), -1.12, 0.92, false)
      ..close();
    canvas.drawPath(
      wedge,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.coral.withValues(alpha: selected ? 0.42 : 0.28),
            AppColors.warmAmber.withValues(alpha: 0.04),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // Metallic bevel rim + subtle inner track rings.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = AppColors.coral.withValues(alpha: selected ? 0.85 : 0.56),
    );
    canvas.drawCircle(
      c,
      r * 0.74,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = AppColors.warmAmber.withValues(alpha: 0.28),
    );

    // Sweeping motion trail arcs hugging the spinning bottle center.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.48),
      -2.3,
      1.6,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = AppColors.warmAmber.withValues(alpha: 0.65),
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.54),
      0.8,
      1.3,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..color = AppColors.flaskMagenta.withValues(alpha: 0.55),
    );

    // 14 warm arcade marquee pin bulbs around the outer ring.
    const bulbs = 14;
    const palette = [AppColors.warmAmber, AppColors.coral, AppColors.lime];
    for (var i = 0; i < bulbs; i++) {
      final a = (i / bulbs) * math.pi * 2;
      final pos = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
      final color = palette[i % palette.length];
      canvas.drawCircle(pos, 2.3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _TurntableRingPainter oldDelegate) =>
      oldDelegate.selected != selected;
}

class _ClubLightGarlandPainter extends CustomPainter {
  const _ClubLightGarlandPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final wire = Path()
      ..moveTo(-10, 12)
      ..quadraticBezierTo(size.width * 0.36, 46, size.width * 0.72, -6);
    canvas.drawPath(
      wire,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AppColors.warmCream.withValues(alpha: 0.2),
    );

    const bulbs = [
      (0.08, 21.0, AppColors.coral),
      (0.22, 27.0, AppColors.warmAmber),
      (0.37, 27.0, AppColors.flaskMagenta),
      (0.52, 20.0, AppColors.warmAmber),
    ];
    for (final (xf, y, color) in bulbs) {
      final center = Offset(size.width * xf, y);
      canvas.drawCircle(
        center,
        14,
        Paint()
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: 0.48), Colors.transparent],
          ).createShader(Rect.fromCircle(center: center, radius: 14)),
      );
      canvas.drawCircle(center, 3.3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeatSpectrumStrip extends StatelessWidget {
  const _HeatSpectrumStrip();

  static const _heats = [
    ('Chill', AppColors.arcadeMint),
    ('Funny', AppColors.lime),
    ('Cheeky', AppColors.warmAmber),
    ('Chaotic', AppColors.coral),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.obsidian.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(AppRadius.button - 2),
        border: Border.all(color: AppColors.coral.withValues(alpha: 0.28)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              for (final (label, color) in _heats)
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                fontSize: 9.8,
                                letterSpacing: 0.3,
                                color: AppColors.warmCream,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: const SizedBox(
              height: 4,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.arcadeMint,
                      AppColors.lime,
                      AppColors.warmAmber,
                      AppColors.coral,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedChip extends StatelessWidget {
  const _SelectedChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final fg = color.computeLuminance() > 0.36
        ? AppColors.obsidian
        : AppColors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: [AppShadows.stickerDrop],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_rounded, size: 11, color: fg),
          const SizedBox(width: 3),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(fontSize: 9, letterSpacing: 0.75, color: fg),
          ),
        ],
      ),
    );
  }
}

class _MiniGhostButton extends StatelessWidget {
  const _MiniGhostButton({
    super.key,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        AppFeedbackScope.maybeRead(context)?.playSelect();
        onTap();
      },
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: accent.withValues(alpha: 0.46)),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(fontSize: 10.5, letterSpacing: 0.4, color: accent),
        ),
      ),
    );
  }
}

class _MiniLaunchPill extends StatelessWidget {
  const _MiniLaunchPill({
    super.key,
    required this.label,
    required this.colors,
    required this.foreground,
    required this.glow,
    required this.onTap,
  });

  final String label;
  final List<Color> colors;
  final Color foreground;
  final Color glow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        AppFeedbackScope.maybeRead(context)?.playButtonTap();
        onTap();
      },
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          gradient: AppGradients.buttonFace(colors),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: [
            AppShadows.stickerDrop,
            AppShadows.neonGlow(
              glow,
              alpha: 0.42,
              blur: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                letterSpacing: 0.8,
                color: foreground,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.play_arrow_rounded, size: 14, color: foreground),
          ],
        ),
      ),
    );
  }
}
