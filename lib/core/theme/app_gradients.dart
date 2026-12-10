import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Centralised gradient definitions and ramp presets for LAFDA LAB's
/// neon house-party arcade visual system.
abstract final class AppGradients {
  // 3D arcade push-button face ramps (top specular -> core -> grounded tail).
  static const List<Color> limeButtonColors = [
    Color(0xFFF6FF99),
    AppColors.lime,
    Color(0xFFD0DF3C),
  ];

  static const List<Color> coralButtonColors = [
    Color(0xFFFF9680),
    AppColors.coral,
    Color(0xFFE5486D),
  ];

  static const List<Color> purpleButtonColors = [
    Color(0xFFA788FF),
    AppColors.electricPurple,
    Color(0xFF6437D6),
  ];

  static const List<Color> surfaceButtonColors = [
    AppColors.surfacePurpleBright,
    AppColors.surfacePurpleHigh,
  ];

  // Game poster backdrop ramps.
  static const List<Color> whosThatPosterColors = [
    Color(0xFF1A0F40),
    Color(0xFF4725A8),
    Color(0xFF8058E8),
  ];

  static const List<Color> dareRoulettePosterColors = [
    Color(0xFF310C2A),
    Color(0xFF7D1B44),
    Color(0xFFE8564F),
  ];

  static const List<Color> impostorPosterColors = [
    Color(0xFF0A0D18),
    Color(0xFF181936),
    Color(0xFF28352B),
  ];

  // Home mood tile gradient ramps.
  static const List<Color> moodUnhingedColors = [
    Color(0xFFFF795F),
    Color(0xFFB52354),
  ];

  static const List<Color> moodRoastModeColors = [
    Color(0xFF8C64F5),
    Color(0xFF4C22B8),
  ];

  static const List<Color> moodBrainGamesColors = [
    Color(0xFF2B6B38),
    Color(0xFF13293D),
  ];

  static const List<Color> moodSpillTheTeaColors = [
    Color(0xFF1D8C8B),
    Color(0xFF144B63),
  ];

  // Deeper companion hues paired 1:1 with [AppColors.avatarPalette].
  static const List<Color> avatarDeepTones = [
    Color(0xFF4F27B8), // Spark (Electric Purple)
    Color(0xFFD63B5D), // Flame (Coral)
    Color(0xFFAAC222), // Star (Lime)
    Color(0xFF1E9B94), // Night Owl (Mint)
    Color(0xFFD9791D), // DJ (Amber)
    Color(0xFFB32F86), // Wildcard (Rose)
    Color(0xFF3E68DA), // Lucky (Periwinkle)
    Color(0xFFCBBBA8), // Chaos (Warm Cream)
  ];

  // Reusable gradient builders.
  static LinearGradient stageBase({
    required Color top,
    required Color mid,
    required Color bottom,
  }) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [top, mid, bottom],
    stops: const [0.0, 0.48, 1.0],
  );

  /// Readability veil layered above full-bleed stage background artwork so
  /// foreground cards and text stay crisp on every screen ratio.
  static LinearGradient stageReadabilityScrim(Color base) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      base.withValues(alpha: 0.28),
      base.withValues(alpha: 0.56),
      base.withValues(alpha: 0.72),
    ],
    stops: const [0.0, 0.5, 1.0],
  );

  static LinearGradient buttonFace(List<Color> colors) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: colors,
  );

  static List<Color> darkSurfaceColors({double opacity = 1.0}) => [
    AppColors.surfacePurpleHigh.withValues(alpha: 0.94 * opacity),
    AppColors.surfacePurple.withValues(alpha: 0.96 * opacity),
  ];

  static LinearGradient surfacePanel(List<Color> colors) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: colors,
  );

  static RadialGradient avatarDisc(Color primary, Color deep) => RadialGradient(
    center: const Alignment(-0.32, -0.36),
    radius: 0.92,
    colors: [Color.lerp(primary, Colors.white, 0.24)!, primary, deep],
    stops: const [0.0, 0.56, 1.0],
  );

  static LinearGradient moodTile(List<Color> colors) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: colors,
  );

  static LinearGradient neonMeter(Color accent) =>
      LinearGradient(colors: [Color.lerp(accent, Colors.white, 0.28)!, accent]);

  static const LinearGradient brandSwoosh = LinearGradient(
    colors: [AppColors.coral, Color(0xFFE53F71)],
  );
}
