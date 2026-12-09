/// Spacing scale used consistently across screens.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  /// Standard horizontal screen gutter.
  static const double screen = 20;
}

/// Thoughtful corner radii (modern and crisp, avoiding overly bubbly shapes).
abstract final class AppRadius {
  static const double sm = 10;
  static const double button = 14;
  static const double card = 18;
  static const double sheet = 24;
  static const double pill = 999;
}

/// Size constraints for comfortable touch targets and responsive layout.
abstract final class AppSizes {
  static const double minTouchTarget = 48;
  static const double primaryButtonHeight = 56;

  /// Caps content width on tablets, foldables, and landscape screens.
  static const double maxContentWidth = 560;
}
