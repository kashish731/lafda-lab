import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_gradients.dart';
import '../theme/app_motion.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';

/// Visual energy palette for [ArcadeButton].
enum ArcadeTone { lime, coral, purple, surface }

/// Tactile 3D arcade push-button with a glossy gradient face, hairline top
/// sheen, soft neon bloom, and solid lower ledge that depresses physically on
/// pointer down.
///
/// Renders an actual [FilledButton] internally so theme semantics and widget
/// tests locating [FilledButton] stay 100% compatible.
class ArcadeButton extends StatefulWidget {
  const ArcadeButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.buttonKey,
    this.icon,
    this.tone = ArcadeTone.coral,
    this.height = 58,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final Key? buttonKey;
  final IconData? icon;
  final ArcadeTone tone;
  final double height;
  final bool expand;

  @override
  State<ArcadeButton> createState() => _ArcadeButtonState();
}

class _ArcadeButtonState extends State<ArcadeButton> {
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled => widget.onPressed != null;

  @override
  void didUpdateWidget(covariant ArcadeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _pressed) {
      _pressed = false;
    }
  }

  void _setPressed(bool value) {
    if (!_enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  void _setFocused(bool value) {
    if (_focused == value) return;
    setState(() => _focused = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final isDown = _pressed && _enabled && !reducedMotion;
    const maxLedge = 4.5;
    final currentLedge = isDown ? 1.5 : maxLedge;
    final radius = BorderRadius.circular(AppRadius.button + 4);

    final (colors, fg, ledge, glow, topSheen) = switch (widget.tone) {
      ArcadeTone.lime => (
        AppGradients.limeButtonColors,
        AppColors.obsidian,
        AppColors.limeLedge,
        AppColors.lime,
        Colors.white.withValues(alpha: 0.72),
      ),
      ArcadeTone.coral => (
        AppGradients.coralButtonColors,
        AppColors.obsidian,
        AppColors.coralLedge,
        AppColors.coral,
        Colors.white.withValues(alpha: 0.52),
      ),
      ArcadeTone.purple => (
        AppGradients.purpleButtonColors,
        AppColors.white,
        AppColors.purpleLedge,
        AppColors.electricPurple,
        Colors.white.withValues(alpha: 0.42),
      ),
      ArcadeTone.surface => (
        AppGradients.surfaceButtonColors,
        AppColors.warmCream,
        AppColors.surfaceLedge,
        AppColors.electricPurple,
        Colors.white.withValues(alpha: 0.16),
      ),
    };

    final buttonLabel = Text(
      widget.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
    );

    final style = FilledButton.styleFrom(
      backgroundColor: Colors.transparent,
      disabledBackgroundColor: Colors.transparent,
      foregroundColor: fg,
      disabledForegroundColor: scheme.onSurface.withValues(alpha: 0.38),
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      minimumSize: Size(widget.expand ? double.infinity : 64, widget.height),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm + 4,
      ),
      shape: RoundedRectangleBorder(borderRadius: radius),
      textStyle: theme.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: 0.55,
      ),
    );

    final innerButton = widget.icon != null
        ? FilledButton.icon(
            key: widget.buttonKey,
            style: style,
            onPressed: widget.onPressed,
            onFocusChange: _setFocused,
            icon: Icon(widget.icon, size: 20),
            label: buttonLabel,
          )
        : FilledButton(
            key: widget.buttonKey,
            style: style,
            onPressed: widget.onPressed,
            onFocusChange: _setFocused,
            child: buttonLabel,
          );

    final isHovered = _hovered && _enabled;
    final isFocused = _focused && _enabled;
    final offsetY = isDown ? 3.0 : (isHovered && !reducedMotion ? -1.0 : 0.0);

    return MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: Listener(
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: Padding(
          padding: const EdgeInsets.only(bottom: maxLedge),
          child: AnimatedScale(
            scale: isDown ? 0.985 : 1.0,
            duration: reducedMotion ? Duration.zero : AppMotion.press,
            curve: isDown ? Curves.easeOutCubic : AppMotion.arcadeBounce,
            child: AnimatedContainer(
              duration: reducedMotion ? Duration.zero : AppMotion.press,
              curve: Curves.easeOut,
              transform: Matrix4.translationValues(0, offsetY, 0),
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: _enabled ? AppGradients.buttonFace(colors) : null,
                color: _enabled
                    ? null
                    : scheme.onSurface.withValues(alpha: 0.09),
                border: Border.all(
                  color: !_enabled
                      ? scheme.outline.withValues(alpha: 0.45)
                      : isFocused
                      ? AppColors.white
                      : topSheen,
                  width: !_enabled ? 1 : (isFocused ? 2.0 : 1.15),
                ),
                boxShadow: _enabled
                    ? AppShadows.arcadeButton(
                        ledge: ledge,
                        ledgeDepth: isHovered && !isDown
                            ? maxLedge + 1.0
                            : currentLedge,
                        glowColor: widget.tone == ArcadeTone.surface
                            ? null
                            : glow,
                        pressed: isDown,
                        hovered: isHovered,
                        focused: isFocused,
                      )
                    : null,
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: SizedBox(
                  width: widget.expand ? double.infinity : null,
                  height: widget.height,
                  child: innerButton,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
