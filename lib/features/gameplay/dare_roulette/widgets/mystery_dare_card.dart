import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/arcade_surface.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/sticker_stamp.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/dare_category.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/prompts.dart';
import '../../../lobby/widgets/mood_option_card.dart';

/// Presents up to three fanned, gilded velvet-noir mystery tarot dare cards
/// (`"PICK YOUR FATE."`).
///
/// Predetermined card contents come strictly from [DareRouletteEngine]; this
/// widget handles visual staging, 3D perspective flip, and single-tap lockout.
class MysteryCardPicker extends StatefulWidget {
  const MysteryCardPicker({
    super.key,
    required this.player,
    required this.category,
    required this.options,
    required this.onCardChosen,
    this.flipDuration = const Duration(milliseconds: 360),
  });

  final Player player;
  final DareCategory category;
  final List<DarePrompt> options;
  final ValueChanged<int> onCardChosen;
  final Duration flipDuration;

  @override
  State<MysteryCardPicker> createState() => _MysteryCardPickerState();
}

class _MysteryCardPickerState extends State<MysteryCardPicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController = AnimationController(
    vsync: this,
    duration: widget.flipDuration,
  );
  int? _lockedIndex;

  @override
  void initState() {
    super.initState();
    _flipController.addStatusListener(_onFlipStatus);
  }

  @override
  void dispose() {
    _flipController
      ..removeStatusListener(_onFlipStatus)
      ..dispose();
    super.dispose();
  }

  void _onFlipStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _lockedIndex == null) return;
    widget.onCardChosen(_lockedIndex!);
  }

  void _handleTap(int index) {
    if (_lockedIndex != null) return;
    AppFeedbackScope.maybeRead(context)?.playCardFlip();

    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    setState(() => _lockedIndex = index);

    if (reducedMotion || widget.flipDuration == Duration.zero) {
      widget.onCardChosen(index);
      return;
    }

    _flipController.duration = widget.flipDuration;
    _flipController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = widget.category.accent;
    final count = widget.options.length;
    final flipCurve = CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOutCubic,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArcadeSurface(
          accentColor: accent,
          borderWidth: 1.6,
          glowAlpha: 0.24,
          gradientColors: [
            accent.withValues(alpha: 0.18),
            const Color(0xFF28153E),
            const Color(0xFF170B26),
          ],
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFE9C982),
                    width: 1.6,
                  ),
                ),
                child: PlayerAvatar(
                  nickname: widget.player.nickname,
                  avatarIndex: widget.player.avatarIndex,
                  size: 52,
                  highlighted: true,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StickerStamp(
                      label: 'PICK YOUR FATE.',
                      backgroundColor: AppColors.lime,
                      fontSize: 10,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${widget.player.nickname}, choose a card',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.72),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.category.icon,
                            size: 12,
                            color: AppColors.warmCream,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${widget.category.label} · ${widget.category.intensityLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.warmCream,
                                fontWeight: FontWeight.w800,
                                fontSize: 11.2,
                              ),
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
        const SizedBox(height: AppSpacing.lg),

        // Soft velvet-table spotlight backdrop framing the fanned tarot spread.
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 0.78,
                      colors: [
                        accent.withValues(alpha: 0.24),
                        const Color(0xFFD9B063).withValues(alpha: 0.10),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.52, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 18),
              child: Row(
                children: [
                  for (var i = 0; i < count; i++) ...[
                    if (i > 0) const SizedBox(width: 9),
                    Expanded(
                      child: _fannedWrapper(
                        context: context,
                        index: i,
                        count: count,
                        selected: _lockedIndex == i,
                        disabled: _lockedIndex != null && _lockedIndex != i,
                        child: _MysteryDareCard(
                          key: Key('mystery-card-$i'),
                          index: i,
                          accent: accent,
                          categoryIcon: widget.category.icon,
                          selected: _lockedIndex == i,
                          disabled: _lockedIndex != null && _lockedIndex != i,
                          flipAnimation: _lockedIndex == i ? flipCurve : null,
                          onTap: _lockedIndex == null
                              ? () => _handleTap(i)
                              : null,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: AppSpacing.md),
        Text(
          _lockedIndex == null
              ? 'Each card hides a different challenge. Tap one to flip.'
              : 'Revealing your fate...',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: _lockedIndex == null ? AppColors.warmCream : AppColors.lime,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs + 3,
            ),
            decoration: BoxDecoration(
              color: const Color(0xC2170D24),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: const Color(0x52D9B36C), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_rounded,
                  size: 14,
                  color: Color(0xFFE9C982),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '$count unique dares sealed · Fresh from the deck',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _fannedWrapper({
    required BuildContext context,
    required int index,
    required int count,
    required bool selected,
    required bool disabled,
    required Widget child,
  }) {
    if (count != 3) return child;
    final angle = selected ? 0.0 : (index - 1) * 0.082;
    final dy = selected
        ? -14.0
        : disabled
        ? 12.0
        : (index == 1 ? -11.0 : 6.0);
    return AnimatedContainer(
      duration: AppMotion.effectiveDuration(context, AppMotion.fast),
      curve: Curves.easeOutCubic,
      transform: Matrix4.identity()..translateByDouble(0.0, dy, 0.0, 1.0),
      child: Transform.rotate(angle: angle, child: child),
    );
  }
}

class _MysteryDareCard extends StatelessWidget {
  const _MysteryDareCard({
    super.key,
    required this.index,
    required this.accent,
    required this.categoryIcon,
    required this.selected,
    required this.disabled,
    required this.flipAnimation,
    required this.onTap,
  });

  static const _roman = ['I', 'II', 'III'];

  final int index;
  final Color accent;
  final IconData categoryIcon;
  final bool selected;
  final bool disabled;
  final Animation<double>? flipAnimation;
  final VoidCallback? onTap;

  List<Color> _velvetColors() {
    if (selected) {
      return const [Color(0xFF6B2CA8), AppColors.flaskMagenta, AppColors.coral];
    }
    return switch (index % 3) {
      0 => const [Color(0xFF471E4F), Color(0xFF281036), Color(0xFF14081E)],
      1 => const [Color(0xFF4F2470), Color(0xFF2B1247), Color(0xFF150924)],
      _ => const [Color(0xFF4C1D42), Color(0xFF290F2F), Color(0xFF14071B)],
    };
  }

  @override
  Widget build(BuildContext context) {
    final label = index < _roman.length ? _roman[index] : '${index + 1}';
    final motion = AppMotion.effectiveDuration(context, AppMotion.fast);

    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: 'Mystery dare card ${index + 1}',
      child: AnimatedOpacity(
        duration: motion,
        opacity: disabled ? 0.24 : 1.0,
        child: AnimatedScale(
          duration: motion,
          scale: disabled ? 0.90 : (selected ? 1.08 : 1.0),
          child: TactilePress(
            enabled: onTap != null,
            child: AnimatedBuilder(
              animation: flipAnimation ?? const AlwaysStoppedAnimation(0.0),
              builder: (context, _) {
                final progress = flipAnimation?.value ?? 0.0;
                final angle = progress * math.pi;
                final showFront = progress >= 0.5;
                final transform = Matrix4.identity()
                  ..setEntry(3, 2, 0.0019)
                  ..rotateY(angle);

                return Transform(
                  alignment: Alignment.center,
                  transform: transform,
                  child: showFront
                      ? Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()..rotateY(math.pi),
                          child: _CardFrontFlash(
                            accent: accent,
                            icon: categoryIcon,
                          ),
                        )
                      : _CardBackFace(
                          romanLabel: label,
                          accent: accent,
                          gradientColors: _velvetColors(),
                          isCenterCard: index == 1,
                          selected: selected,
                          onTap: onTap,
                        ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CardBackFace extends StatelessWidget {
  const _CardBackFace({
    required this.romanLabel,
    required this.accent,
    required this.gradientColors,
    required this.isCenterCard,
    required this.selected,
    required this.onTap,
  });

  static const Color _goldBright = Color(0xFFF3DAA2);
  static const Color _goldMid = Color(0xFFC9A055);

  final String romanLabel;
  final Color accent;
  final List<Color> gradientColors;
  final bool isCenterCard;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.card + 2);
    final borderColor = selected
        ? AppColors.lime
        : (isCenterCard ? _goldBright : _goldMid.withValues(alpha: 0.85));

    return AspectRatio(
      aspectRatio: 0.56,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          border: Border.all(
            color: borderColor,
            width: selected ? 2.4 : (isCenterCard ? 1.9 : 1.5),
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? AppColors.limeLedge
                  : const Color(0xFF4E3716).withValues(alpha: 0.9),
              offset: const Offset(0, 4.5),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.58),
              blurRadius: 16,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: (selected ? AppColors.lime : accent).withValues(
                alpha: selected ? 0.52 : (isCenterCard ? 0.30 : 0.18),
              ),
              blurRadius: selected ? 24 : 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: _TarotBackFiligreePainter(
                      accent: accent,
                      isCenterCard: isCenterCard,
                      selected: selected,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 10,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              romanLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: _goldBright,
                                fontSize: 11,
                                letterSpacing: 0.8,
                              ),
                            ),
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 11,
                              color: selected ? AppColors.lime : accent,
                            ),
                          ],
                        ),
                        // Embossed obsidian & antique-gold wax-seal medallion.
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              center: Alignment(-0.25, -0.3),
                              colors: [
                                Color(0xFF2C1642),
                                Color(0xFF140921),
                                Color(0xFF0A0412),
                              ],
                            ),
                            border: Border.all(
                              color: selected ? AppColors.lime : _goldBright,
                              width: 2.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (selected ? AppColors.lime : accent)
                                    .withValues(alpha: 0.44),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                          child: Container(
                            margin: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accent.withValues(alpha: 0.55),
                                width: 0.9,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '?',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: selected ? AppColors.lime : _goldBright,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'FATE',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.warmCream.withValues(
                                  alpha: 0.92,
                                ),
                                fontSize: 9.2,
                                letterSpacing: 1.8,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Transform.rotate(
                                  angle: math.pi,
                                  child: Text(
                                    romanLabel,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: _goldBright.withValues(alpha: 0.7),
                                      fontSize: 9.5,
                                    ),
                                  ),
                                ),
                              ],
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
    );
  }
}

class _CardFrontFlash extends StatelessWidget {
  const _CardFrontFlash({required this.accent, required this.icon});

  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 0.56,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card + 2),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [const Color(0xFFF6E2AE), AppColors.lime, accent],
          ),
          border: Border.all(color: AppColors.white, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: AppColors.lime.withValues(alpha: 0.58),
              blurRadius: 24,
            ),
          ],
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.obsidian,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.lime, size: 26),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'SEALED',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.obsidian,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarotBackFiligreePainter extends CustomPainter {
  const _TarotBackFiligreePainter({
    required this.accent,
    required this.isCenterCard,
    required this.selected,
  });

  final Color accent;
  final bool isCenterCard;
  final bool selected;

  static const Color _gold = Color(0xFFE8C882);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);

    // Subtle radial ambient ember glowing behind center emblem.
    canvas.drawCircle(
      c,
      size.height * 0.42,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (selected ? AppColors.lime : accent).withValues(
              alpha: isCenterCard ? 0.30 : 0.20,
            ),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: size.height * 0.42)),
    );

    // Engraved double hairline rectangular bezel frames.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(5.5, 5.5, size.width - 11, size.height - 11),
        const Radius.circular(11),
      ),
      Paint()
        ..color = _gold.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(8.5, 8.5, size.width - 17, size.height - 17),
        const Radius.circular(8.5),
      ),
      Paint()
        ..color = accent.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );

    // Diagonal metallic holographic gloss ribbons.
    final mainSheen = Path()
      ..moveTo(-12, size.height * 0.32)
      ..lineTo(size.width + 12, size.height * 0.11)
      ..lineTo(size.width + 12, size.height * 0.24)
      ..lineTo(-12, size.height * 0.45)
      ..close();
    canvas.drawPath(
      mainSheen,
      Paint()..color = Colors.white.withValues(alpha: 0.085),
    );
    final thinSheen = Path()
      ..moveTo(-12, size.height * 0.49)
      ..lineTo(size.width + 12, size.height * 0.28)
      ..lineTo(size.width + 12, size.height * 0.32)
      ..lineTo(-12, size.height * 0.53)
      ..close();
    canvas.drawPath(thinSheen, Paint()..color = _gold.withValues(alpha: 0.08));

    // Vertical & horizontal hairline axis with small ornamental star pips.
    final axisPaint = Paint()
      ..color = _gold.withValues(alpha: 0.28)
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(c.dx, size.height * 0.16),
      Offset(c.dx, size.height * 0.80),
      axisPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.14, c.dy),
      Offset(size.width * 0.86, c.dy),
      axisPaint,
    );
    for (final y in [size.height * 0.18, size.height * 0.78]) {
      final d = Path()
        ..moveTo(c.dx, y - 4)
        ..lineTo(c.dx + 3, y)
        ..lineTo(c.dx, y + 4)
        ..lineTo(c.dx - 3, y)
        ..close();
      canvas.drawPath(d, Paint()..color = _gold.withValues(alpha: 0.55));
    }

    // Sixteen fine astral sunburst rays radiating behind the wax seal.
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      final long = i.isEven;
      final rx = size.width * (long ? 0.41 : 0.28);
      final ry = size.height * (long ? 0.27 : 0.19);
      canvas.drawLine(
        c,
        Offset(c.dx + math.cos(a) * rx, c.dy + math.sin(a) * ry),
        Paint()
          ..color = (long ? _gold : accent).withValues(
            alpha: long ? 0.26 : 0.22,
          )
          ..strokeWidth = long ? 0.85 : 0.65,
      );
    }

    // Fine concentric orbital ellipse framing the diamond crest.
    canvas.drawCircle(
      c,
      size.width * 0.34,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85
        ..color = _gold.withValues(alpha: 0.34),
    );

    // Double arched tarot diamond motif.
    for (final (factor, stroke) in [(1.0, true), (0.76, false)]) {
      final diamond = Path()
        ..moveTo(c.dx, c.dy - size.height * 0.26 * factor)
        ..lineTo(c.dx + size.width * 0.37 * factor, c.dy)
        ..lineTo(c.dx, c.dy + size.height * 0.26 * factor)
        ..lineTo(c.dx - size.width * 0.37 * factor, c.dy)
        ..close();
      canvas.drawPath(
        diamond,
        Paint()
          ..color = stroke
              ? _gold.withValues(alpha: 0.50)
              : accent.withValues(alpha: 0.16)
          ..style = stroke ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = 1.05,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TarotBackFiligreePainter oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.isCenterCard != isCenterCard ||
      oldDelegate.selected != selected;
}
