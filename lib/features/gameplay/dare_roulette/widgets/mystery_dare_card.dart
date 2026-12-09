import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/app_feedback_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/player_avatar.dart';
import '../../../../core/widgets/tactile_press.dart';
import '../../../../domain/models/dare_category.dart';
import '../../../../domain/models/player.dart';
import '../../../../domain/models/prompts.dart';
import '../../../lobby/widgets/mood_option_card.dart';

/// Presents up to three face-down mystery dare cards ("PICK YOUR FATE.").
///
/// The cards' contents are predetermined by [DareRouletteEngine]; this widget
/// only handles visual flip animation and locks out the remaining cards on tap.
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
    AppFeedbackScope.maybeRead(context)?.playReveal();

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                PlayerAvatar(
                  nickname: widget.player.nickname,
                  avatarIndex: widget.player.avatarIndex,
                  size: 48,
                  highlighted: true,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PICK YOUR FATE.',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.lime,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.player.nickname}, choose a card',
                        style: theme.textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.category.label} · ${widget.category.intensityLabel}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            for (var i = 0; i < widget.options.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: _MysteryDareCard(
                  key: Key('mystery-card-$i'),
                  index: i,
                  accent: accent,
                  selected: _lockedIndex == i,
                  disabled: _lockedIndex != null && _lockedIndex != i,
                  flipAnimation: _lockedIndex == i ? _flipController : null,
                  onTap: _lockedIndex == null ? () => _handleTap(i) : null,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          _lockedIndex == null
              ? 'Each card hides a different challenge. Tap one to reveal.'
              : 'Revealing your fate...',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _MysteryDareCard extends StatelessWidget {
  const _MysteryDareCard({
    super.key,
    required this.index,
    required this.accent,
    required this.selected,
    required this.disabled,
    required this.flipAnimation,
    required this.onTap,
  });

  static const _roman = ['I', 'II', 'III'];

  final int index;
  final Color accent;
  final bool selected;
  final bool disabled;
  final Animation<double>? flipAnimation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = index < _roman.length ? _roman[index] : '${index + 1}';

    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: 'Mystery dare card ${index + 1}',
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: disabled ? 0.32 : 1.0,
        child: TactilePress(
          enabled: onTap != null,
          child: AnimatedBuilder(
            animation: flipAnimation ?? const AlwaysStoppedAnimation(0.0),
            builder: (context, _) {
              final progress = flipAnimation?.value ?? 0.0;
              final angle = progress * math.pi;
              final showFront = progress >= 0.5;
              final transform = Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..rotateY(angle);

              return Transform(
                alignment: Alignment.center,
                transform: transform,
                child: showFront
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: _CardFrontFlash(accent: accent),
                      )
                    : _CardBackFace(
                        romanLabel: label,
                        accent: accent,
                        selected: selected,
                        onTap: onTap,
                      ),
              );
            },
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
    required this.selected,
    required this.onTap,
  });

  final String romanLabel;
  final Color accent;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 0.68,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.surfacePurpleBright, AppColors.surfacePurple],
          ),
          border: Border.all(
            color: selected ? AppColors.lime : accent.withValues(alpha: 0.65),
            width: selected ? 2.2 : 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: (selected ? AppColors.lime : accent).withValues(
                alpha: selected ? 0.25 : 0.12,
              ),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.card),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: _MysteryCardBackPainter(accent: accent)),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          romanLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accent,
                          ),
                        ),
                      ),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.midnightDeep.withValues(alpha: 0.8),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.7),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '?',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppColors.lime,
                          ),
                        ),
                      ),
                      Text(
                        'TAP',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.mutedCream,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardFrontFlash extends StatelessWidget {
  const _CardFrontFlash({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 0.68,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.card),
          color: AppColors.surfacePurpleHigh,
          border: Border.all(color: AppColors.lime, width: 2),
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, color: accent, size: 28),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'SEALED',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.lime,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MysteryCardBackPainter extends CustomPainter {
  const _MysteryCardBackPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final insetRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, 8, size.width - 16, size.height - 16),
      const Radius.circular(11),
    );
    canvas.drawRRect(
      insetRect,
      Paint()
        ..color = accent.withValues(alpha: 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    final cx = size.width / 2;
    final cy = size.height / 2;
    final diamond = Path()
      ..moveTo(cx, cy - size.height * 0.22)
      ..lineTo(cx + size.width * 0.28, cy)
      ..lineTo(cx, cy + size.height * 0.22)
      ..lineTo(cx - size.width * 0.28, cy)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()
        ..color = accent.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _MysteryCardBackPainter oldDelegate) =>
      oldDelegate.accent != accent;
}
