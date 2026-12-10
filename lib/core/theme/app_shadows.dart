import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Centralised lighting, shadow, 3D arcade ledge, and neon bloom tokens.
abstract final class AppShadows {
  /// Hard offset grounding beneath comic-arcade stickers and avatar discs.
  static final BoxShadow stickerDrop = BoxShadow(
    color: AppColors.obsidian.withValues(alpha: 0.72),
    offset: const Offset(0, 2.5),
    blurRadius: 0,
  );

  /// Crisp drop depth for bold display text placed directly over bright stages.
  static const List<Shadow> displayTextDepth = [
    Shadow(color: AppColors.obsidian, offset: Offset(0, 2.5)),
  ];

  /// Subtle drop depth for tile titles above gradient mood fills.
  static const List<Shadow> tileTitleDepth = [
    Shadow(color: Color(0x66090612), offset: Offset(0, 1.5)),
  ];

  /// Crisp drop depth for foreground light icons inside badges.
  static final List<Shadow> iconDepth = [
    Shadow(
      color: AppColors.obsidian.withValues(alpha: 0.45),
      offset: const Offset(0, 1.5),
    ),
  ];

  /// Soft radial neon bloom emitted behind key artwork, mascots, or pills.
  static BoxShadow neonGlow(
    Color color, {
    double alpha = 0.36,
    double blur = 20,
    double spread = 0,
    Offset offset = const Offset(0, 6),
  }) => BoxShadow(
    color: color.withValues(alpha: alpha),
    blurRadius: blur,
    spreadRadius: spread,
    offset: offset,
  );

  /// Tactile shadow stack for 3D push-buttons across resting, hovered,
  /// keyboard-focused, and depressed states.
  static List<BoxShadow> arcadeButton({
    required Color ledge,
    required double ledgeDepth,
    Color? glowColor,
    bool pressed = false,
    bool hovered = false,
    bool focused = false,
  }) => [
    BoxShadow(color: ledge, offset: Offset(0, ledgeDepth), blurRadius: 0),
    if (glowColor != null)
      neonGlow(
        glowColor,
        alpha: pressed
            ? 0.22
            : hovered
            ? 0.48
            : 0.34,
        blur: pressed
            ? 12
            : hovered
            ? 26
            : 22,
        offset: const Offset(0, 8),
      ),
    if (focused)
      neonGlow(
        AppColors.lime,
        alpha: 0.55,
        blur: 14,
        spread: 1.5,
        offset: Offset.zero,
      ),
  ];

  /// Grounding ledge and optional ambient neon spill for dark stage panels.
  static List<BoxShadow>? arcadeSurface({
    required bool isDark,
    bool showBottomLedge = true,
    Color? accentColor,
    double glowAlpha = 0.0,
    bool elevatedHover = false,
  }) {
    if (!isDark) return null;
    final effectiveGlow = elevatedHover && accentColor != null
        ? (glowAlpha < 0.24 ? 0.24 : glowAlpha + 0.08)
        : glowAlpha;
    return [
      if (showBottomLedge)
        BoxShadow(
          color: const Color(0xCC090612),
          offset: Offset(0, elevatedHover ? 5 : 4),
          blurRadius: 0,
        ),
      if (effectiveGlow > 0 && accentColor != null)
        neonGlow(
          accentColor,
          alpha: effectiveGlow.clamp(0.0, 0.85),
          blur: elevatedHover ? 28 : 24,
          offset: const Offset(0, 8),
        ),
    ];
  }

  /// Layered elevation stack for circular player avatar stickers.
  static List<BoxShadow> avatarSticker({
    required Color accent,
    required bool highlighted,
  }) => [
    stickerDrop,
    if (highlighted)
      neonGlow(
        AppColors.lime,
        alpha: 0.56,
        blur: 16,
        spread: 1.5,
        offset: Offset.zero,
      )
    else
      neonGlow(accent, alpha: 0.30, blur: 10, offset: const Offset(0, 3)),
  ];

  /// Elevation and neon selection bloom for 2×2 mood bumper tiles.
  static List<BoxShadow> moodTile({
    required Color ledge,
    required Color accent,
    required bool selected,
    bool hovered = false,
  }) => [
    BoxShadow(color: ledge, offset: const Offset(0, 3.5), blurRadius: 0),
    if (selected || hovered)
      neonGlow(
        selected ? accent : AppColors.warmCream,
        alpha: selected ? 0.48 : 0.16,
        blur: selected ? 18 : 14,
        offset: const Offset(0, 6),
      ),
  ];
}
