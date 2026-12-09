# Environment Audit

Audited during Milestone 0 setup and updated after Android toolchain verification.

## Summary

| Component | Status | Details |
|---|---|---|
| Operating System | Ready | Windows 11 (`Microsoft Windows NT 10.0.26300.0`, 26H2) |
| Flutter SDK | Ready (on `PATH`) | `3.50.2` (`stable` channel) at `D:\dev\flutter` |
| Dart SDK | Ready (bundled with Flutter) | `3.14.2` |
| Git | Ready | `2.54.0.windows.1` |
| Java / JDK | Ready | Android Studio bundled JetBrains Runtime (`21.0.8`) and Oracle JDK `24.0.2+12-54` |
| Android Studio | Ready | `Android Studio` `AI-251.27812.49.2514.14217341` (`AndroidStudio2025.1.4`) |
| Android SDK | Ready | Located at `%LOCALAPPDATA%\Android\Sdk` (`platforms/android-36`, `build-tools/35.0.0`, `build-tools/36.0.0`, `build-tools/36.1.0`, `ndk/28.2.13676358`) |
| Android Command-line Tools (`cmdline-tools`) | Ready | Installed via Android Studio SDK Manager (`flutter doctor -v` passes with no issues) |
| Android Debug Bridge (`adb`) | Ready | Version `1.0.41` (`36.0.0-13206524`) at `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe` |
| Android Debug APK Build | Verified | `flutter build apk --debug` builds `build\app\outputs\flutter-apk\app-debug.apk` |
| Android Emulator / AVD | Ready | Emulator `36.2.11.0`; AVD `Pixel_9_Pro` present in `%USERPROFILE%\.android\avd` |
| Visual Studio Build Tools | Ready | Visual Studio Build Tools 2022 (`17.14.36705.20`) with Windows 10 SDK `10.0.26100.0` |
