import 'dart:ui' show Color;

/// Centralised visual colour tokens for LAFDA LAB.
///
/// Built around Deep Midnight Purple (`#171321`), Electric Purple (`#8058E8`),
/// Coral Flare (`#FF795F`), Neon Lime (`#E9F56C`), and Warm Cream (`#F7F0E8`),
/// deepened with Obsidian (`#0D0916`) so neon accents bloom sharply and paired
/// with two bridge tokens drawn directly from existing brand assets:
/// Flask Magenta (`#E836C9`) and Arcade Mint (`#56D4C8`).
abstract final class AppColors {
  // Core brand tokens.
  static const Color midnight = Color(0xFF171321);
  static const Color electricPurple = Color(0xFF8058E8);
  static const Color coral = Color(0xFFFF795F);
  static const Color lime = Color(0xFFE9F56C);
  static const Color warmCream = Color(0xFFF7F0E8);

  // Supporting neon bridge tokens.
  static const Color flaskMagenta = Color(0xFFE836C9);
  static const Color arcadeMint = Color(0xFF56D4C8);
  static const Color warmAmber = Color(0xFFFFB85C);
  static const Color electricRose = Color(0xFFE86BB5);
  static const Color periwinkle = Color(0xFF7CA7FF);

  // Dark stage & surface hierarchy (obsidian -> midnight -> panels -> highlight).
  static const Color obsidian = Color(0xFF0D0916);
  static const Color midnightDeep = Color(0xFF100D18);
  static const Color indigoStage = Color(0xFF261A42);
  static const Color surfacePurple = Color(0xFF211834);
  static const Color surfacePurpleHigh = Color(0xFF2E2248);
  static const Color surfacePurpleBright = Color(0xFF3E2E61);

  // Dedicated 3D arcade push-button bottom ledges.
  static const Color limeLedge = Color(0xFF8F9C1B);
  static const Color coralLedge = Color(0xFF972742);
  static const Color purpleLedge = Color(0xFF3E1F93);
  static const Color surfaceLedge = Color(0xFF0B0714);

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
  static const Color mutedCream = Color(0xFFC7BCD8);
  static const Color subtleCream = Color(0xFF9689AD);
  static const Color outlineDark = Color(0xFF43355F);
  static const Color outlineBright = Color(0xFF66528F);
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
    arcadeMint,
    warmAmber,
    electricRose,
    periwinkle,
    warmCream,
  ];
}
