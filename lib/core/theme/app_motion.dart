import 'package:material_ui/material_ui.dart';

/// Centralised motion durations and easing curves for LAFDA LAB.
///
/// Use [effectiveDuration] to automatically collapse transitions to
/// [Duration.zero] when the user has enabled reduced-motion accessibility.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration standard = Duration(milliseconds: 200);
  static const Duration pageTransition = Duration(milliseconds: 220);
  static const Duration pageReverse = Duration(milliseconds: 180);
  static const Duration reveal = Duration(milliseconds: 250);
  static const Duration heroEntrance = Duration(milliseconds: 700);

  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve revealCurve = Curves.easeOutBack;

  /// Returns [Duration.zero] when platform reduced-motion is enabled.
  static Duration effectiveDuration(BuildContext context, Duration normal) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : normal;
  }
}
