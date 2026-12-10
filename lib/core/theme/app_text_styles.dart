import 'package:material_ui/material_ui.dart';

/// Expressive offline typography pairing for LAFDA LAB.
///
/// - **Rubik** (variable, OFL) drives punchy arcade headlines, game posters,
///   tilted sticker stamps, and primary buzzer labels.
/// - **Plus Jakarta Sans** (variable, OFL) keeps prompts, instructions, and
///   controls crisp and scannable at table viewing distance.
///
/// Both `fontWeight` and explicit `FontVariation.weight(...)` are set so
/// variable fonts render at their true bold/black stroke weights across Android
/// Skia and Impeller backends.
abstract final class AppTextStyles {
  static const String displayFamily = 'Rubik';
  static const String bodyFamily = 'PlusJakartaSans';

  static const TextStyle displayLarge = TextStyle(
    fontFamily: displayFamily,
    fontSize: 38,
    height: 1.03,
    fontWeight: FontWeight.w900,
    fontVariations: [FontVariation.weight(900)],
    letterSpacing: -0.9,
  );

  static const TextStyle display = TextStyle(
    fontFamily: displayFamily,
    fontSize: 32,
    height: 1.06,
    fontWeight: FontWeight.w900,
    fontVariations: [FontVariation.weight(900)],
    letterSpacing: -0.75,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontFamily: displayFamily,
    fontSize: 25,
    height: 1.12,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation.weight(800)],
    letterSpacing: -0.45,
  );

  static const TextStyle heading = TextStyle(
    fontFamily: displayFamily,
    fontSize: 21.5,
    height: 1.16,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation.weight(800)],
    letterSpacing: -0.3,
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamily: displayFamily,
    fontSize: 19,
    height: 1.2,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation.weight(800)],
    letterSpacing: -0.2,
  );

  static const TextStyle title = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16.5,
    height: 1.24,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation.weight(800)],
    letterSpacing: -0.1,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    height: 1.44,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation.weight(500)],
  );

  static const TextStyle body = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14.5,
    height: 1.44,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation.weight(500)],
  );

  static const TextStyle label = TextStyle(
    fontFamily: displayFamily,
    fontSize: 14.5,
    height: 1.15,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation.weight(800)],
    letterSpacing: 0.45,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 12.8,
    height: 1.32,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation.weight(600)],
  );

  static const TextStyle kicker = TextStyle(
    fontFamily: displayFamily,
    fontSize: 11.2,
    height: 1.15,
    fontWeight: FontWeight.w800,
    fontVariations: [FontVariation.weight(800)],
    letterSpacing: 1.1,
  );

  /// Helper for countdown clocks and live score counters so digits stay locked
  /// horizontally while ticking.
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static const TextTheme textTheme = TextTheme(
    displayLarge: displayLarge,
    displayMedium: display,
    headlineMedium: headlineMedium,
    headlineSmall: heading,
    titleLarge: titleLarge,
    titleMedium: title,
    bodyLarge: bodyLarge,
    bodyMedium: body,
    labelLarge: label,
    bodySmall: caption,
    labelSmall: kicker,
  );
}
