import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// Light and dark themes built from the centralised visual tokens.
abstract final class AppTheme {
  static const ThemeMode initialThemeMode = ThemeMode.dark;

  static ThemeData dark() => _build(_darkScheme);

  static ThemeData light() => _build(_lightScheme);

  /// Status/navigation bar icon style for screens without an [AppBar].
  static SystemUiOverlayStyle overlayStyleFor(Brightness brightness) =>
      brightness == Brightness.dark
      ? SystemUiOverlayStyle.light
      : SystemUiOverlayStyle.dark;

  static const ColorScheme _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.electricPurple,
    onPrimary: AppColors.white,
    secondary: AppColors.coral,
    onSecondary: AppColors.midnight,
    tertiary: AppColors.lime,
    onTertiary: AppColors.midnight,
    error: AppColors.errorOnDark,
    onError: AppColors.midnight,
    surface: AppColors.midnight,
    onSurface: AppColors.warmCream,
    onSurfaceVariant: AppColors.mutedCream,
    surfaceContainerLowest: AppColors.midnightDeep,
    surfaceContainerLow: AppColors.surfacePurple,
    surfaceContainer: AppColors.surfacePurple,
    surfaceContainerHigh: AppColors.surfacePurpleHigh,
    surfaceContainerHighest: AppColors.surfacePurpleBright,
    outline: AppColors.outlineDark,
    outlineVariant: AppColors.outlineBright,
  );

  static const ColorScheme _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.electricPurple,
    onPrimary: AppColors.white,
    secondary: AppColors.coral,
    onSecondary: AppColors.midnight,
    tertiary: AppColors.surfacePurple,
    onTertiary: AppColors.warmCream,
    error: AppColors.errorOnLight,
    onError: AppColors.white,
    surface: AppColors.warmCream,
    onSurface: AppColors.midnight,
    onSurfaceVariant: AppColors.mutedInk,
    surfaceContainerLowest: AppColors.white,
    surfaceContainerLow: AppColors.surfaceLight,
    surfaceContainer: AppColors.surfaceLight,
    surfaceContainerHigh: AppColors.white,
    surfaceContainerHighest: AppColors.white,
    outline: AppColors.outlineLight,
    outlineVariant: AppColors.outlineLight,
  );

  static ThemeData _build(ColorScheme scheme) {
    final textTheme = AppTextStyles.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button),
    );
    final disabledBackground = scheme.onSurface.withValues(alpha: 0.1);
    final disabledForeground = scheme.onSurface.withValues(alpha: 0.42);
    final subtleBorder = BorderSide(
      color: scheme.outline.withValues(alpha: 0.85),
      width: 1,
    );

    OutlineInputBorder inputBorder(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        systemOverlayStyle: overlayStyleFor(scheme.brightness),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.secondary,
          foregroundColor: scheme.onSecondary,
          disabledBackgroundColor: disabledBackground,
          disabledForegroundColor: disabledForeground,
          elevation: 0,
          minimumSize: const Size(64, AppSizes.primaryButtonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: textTheme.labelLarge,
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          disabledForegroundColor: disabledForeground,
          minimumSize: const Size(64, AppSizes.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 4,
          ),
          textStyle: textTheme.labelLarge,
          side: BorderSide(color: scheme.outlineVariant, width: 1.25),
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(
            AppSizes.minTouchTarget,
            AppSizes.minTouchTarget,
          ),
          textStyle: textTheme.labelLarge,
          shape: buttonShape,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(
            AppSizes.minTouchTarget,
            AppSizes.minTouchTarget,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: subtleBorder,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: subtleBorder,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: scheme.outlineVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        hintStyle: AppTextStyles.body.copyWith(color: scheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: inputBorder(scheme.outline),
        enabledBorder: inputBorder(scheme.outline),
        disabledBorder: inputBorder(scheme.outline.withValues(alpha: 0.4)),
        focusedBorder: inputBorder(scheme.primary, 1.8),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, 1.8),
        errorStyle: AppTextStyles.caption.copyWith(color: scheme.error),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.surfaceContainerHigh,
        contentTextStyle: AppTextStyles.body.copyWith(color: scheme.onSurface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          side: subtleBorder,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline.withValues(alpha: 0.8),
        thickness: 1,
      ),
    );
  }
}
