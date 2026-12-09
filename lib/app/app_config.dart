/// Central app metadata.
///
/// Every visible app-name reference in Dart code must read from
/// [AppConfig.appName] so branding stays centralised in one place.
///
/// Platform launcher labels live outside Dart and must be updated separately:
/// - Android: `android/app/src/main/AndroidManifest.xml` (`android:label`)
/// - iOS: `ios/Runner/Info.plist` (`CFBundleDisplayName`)
abstract final class AppConfig {
  static const String appName = 'LAFDA LAB';

  static const bool isWorkingTitle = false;

  static const String tagline = 'Where chaos becomes a core memory.';

  /// Human-readable development stage, shown in Settings > About.
  static const String buildStage = 'MVP Closed-Testing Build';
}
