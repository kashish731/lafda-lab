import 'package:material_ui/material_ui.dart';

import '../theme/app_gradients.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';

/// Layered neon-glass stage panel with vertical gradient sheen, crisp accented
/// rim border, subtle 3D grounding shadow, and optional left neon color rail.
class ArcadeSurface extends StatelessWidget {
  const ArcadeSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.accentColor,
    this.borderWidth = 1.4,
    this.glowAlpha = 0.0,
    this.radius = AppRadius.card,
    this.gradientColors,
    this.showBottomLedge = true,
    this.leftRailColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final double borderWidth;
  final double glowAlpha;
  final double radius;
  final List<Color>? gradientColors;
  final bool showBottomLedge;
  final Color? leftRailColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = accentColor ?? scheme.outlineVariant;
    final borderRadius = BorderRadius.circular(radius);

    final colors =
        gradientColors ??
        (isDark
            ? AppGradients.darkSurfaceColors()
            : [scheme.surfaceContainerHigh, scheme.surfaceContainer]);

    Widget content = Padding(padding: padding, child: child);
    if (leftRailColor != null) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: leftRailColor!, width: 4.5)),
        ),
        child: content,
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: AppGradients.surfacePanel(colors),
        border: Border.all(
          color: accentColor != null
              ? accent.withValues(alpha: 0.72)
              : scheme.outlineVariant.withValues(alpha: 0.55),
          width: borderWidth,
        ),
        boxShadow: AppShadows.arcadeSurface(
          isDark: isDark,
          showBottomLedge: showBottomLedge,
          accentColor: accentColor,
          glowAlpha: glowAlpha,
        ),
      ),
      child: ClipRRect(borderRadius: borderRadius, child: content),
    );
  }
}
