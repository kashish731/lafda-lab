import 'package:material_ui/material_ui.dart';

/// Expressive yet disciplined typography scale.
///
/// Uses the platform default sans-serif (Roboto on Android, SF Pro on iOS)
/// for offline reliability and crisp rendering across screen densities.
abstract final class AppTextStyles {
  static const TextStyle display = TextStyle(
    fontSize: 34,
    height: 1.08,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.9,
  );

  static const TextStyle heading = TextStyle(
    fontSize: 22,
    height: 1.18,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
  );

  static const TextStyle title = TextStyle(
    fontSize: 17,
    height: 1.24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.15,
  );

  static const TextStyle body = TextStyle(
    fontSize: 15.5,
    height: 1.46,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle label = TextStyle(
    fontSize: 15,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 13,
    height: 1.35,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle kicker = TextStyle(
    fontSize: 11.5,
    height: 1.2,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.1,
  );

  static const TextTheme textTheme = TextTheme(
    displayMedium: display,
    headlineSmall: heading,
    titleLarge: heading,
    titleMedium: title,
    bodyLarge: body,
    bodyMedium: body,
    labelLarge: label,
    bodySmall: caption,
    labelSmall: kicker,
  );
}
