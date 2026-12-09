import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Subtle late-night atmospheric backdrop behind primary screens.
///
/// Keeps the canvas deep and readable while adding restrained depth so screens
/// feel crafted rather than flat.
class AmbientBackdrop extends StatelessWidget {
  const AmbientBackdrop({
    super.key,
    required this.child,
    this.accentColor = AppColors.electricPurple,
    this.secondaryGlow = AppColors.coral,
  });

  final Widget child;
  final Color accentColor;
  final Color secondaryGlow;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!isDark) return child;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.midnight),
        Positioned(
          top: -110,
          right: -90,
          child: IgnorePointer(
            child: _GlowOrb(
              diameter: 300,
              color: accentColor.withValues(alpha: 0.16),
            ),
          ),
        ),
        Positioned(
          top: 220,
          left: -130,
          child: IgnorePointer(
            child: _GlowOrb(
              diameter: 260,
              color: secondaryGlow.withValues(alpha: 0.09),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.diameter, required this.color});

  final double diameter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}
