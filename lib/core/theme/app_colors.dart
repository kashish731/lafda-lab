import 'dart:ui' show Color;

/// Centralised visual colour tokens for the app.
///
/// Built around Deep Midnight Purple (`#171321`), Electric Purple (`#8058E8`),
/// Coral Orange (`#FF795F`), Neon Lime (`#E9F56C`), and Warm Cream (`#F7F0E8`).
abstract final class AppColors {
  // Core brand tokens.
  static const Color midnight = Color(0xFF171321);
  static const Color electricPurple = Color(0xFF8058E8);
  static const Color coral = Color(0xFFFF795F);
  static const Color lime = Color(0xFFE9F56C);
  static const Color warmCream = Color(0xFFF7F0E8);

  // Dark surface hierarchy (recessed -> base -> elevated -> highlight).
  static const Color midnightDeep = Color(0xFF100D18);
  static const Color surfacePurple = Color(0xFF231C32);
  static const Color surfacePurpleHigh = Color(0xFF302644);
  static const Color surfacePurpleBright = Color(0xFF3C3054);

  // Semantic roles (dark-first defaults aligned to the core palette).
  static const Color primary = electricPurple;
  static const Color secondary = coral;
  static const Color accent = lime;
  static const Color surface = surfacePurple;
  static const Color surfaceElevated = surfacePurpleHigh;
  static const Color textPrimary = warmCream;
  static const Color textSecondary = mutedCream;
  static const Color success = lime;
  static const Color warning = coral;
  static const Color error = errorOnDark;

  // Derived supporting tones (tuned for accessible contrast).
  static const Color white = Color(0xFFFFFFFF);
  static const Color mutedCream = Color(0xFFB9AEC8);
  static const Color subtleCream = Color(0xFF8E82A1);
  static const Color outlineDark = Color(0xFF3E3354);
  static const Color outlineBright = Color(0xFF564774);
  static const Color errorOnDark = Color(0xFFFF9A8C);

  // Light theme supporting tones.
  static const Color surfaceLight = Color(0xFFFFFBF7);
  static const Color mutedInk = Color(0xFF5A5066);
  static const Color outlineLight = Color(0xFFD9CFC4);
  static const Color errorOnLight = Color(0xFFB3261E);

  // Curated 8-colour avatar palette for distinct player identity around a table.
  static const List<Color> avatarPalette = [
    electricPurple,
    coral,
    lime,
    Color(0xFF56D4C8), // Mint teal
    Color(0xFFFFB85C), // Warm amber
    Color(0xFFE86BB5), // Electric rose
    Color(0xFF7CA7FF), // Periwinkle blue
    warmCream,
  ];
}
