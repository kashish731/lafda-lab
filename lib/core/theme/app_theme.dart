import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// Light and dark themes built from the centralised neon-arcade visual tokens.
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
    onSecondary: AppColors.obsidian,
    tertiary: AppColors.lime,
    onTertiary: AppColors.obsidian,
    error: AppColors.errorOnDark,
    onError: AppColors.obsidian,
    surface: AppColors.obsidian,
    onSurface: AppColors.warmCream,
    onSurfaceVariant: AppColors.mutedCream,
    surfaceContainerLowest: AppColors.obsidian,
    surfaceContainerLow: AppColors.midnight,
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
    final isDark = scheme.brightness == Brightness.dark;
    final textTheme = AppTextStyles.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.button + 4),
    );
    final disabledBackground = scheme.onSurface.withValues(alpha: 0.1);
    final disabledForeground = scheme.onSurface.withValues(alpha: 0.4);
    final cardBorder = BorderSide(
      color: isDark
          ? AppColors.outlineBright.withValues(alpha: 0.62)
          : scheme.outline.withValues(alpha: 0.9),
      width: isDark ? 1.25 : 1,
    );

    OutlineInputBorder inputBorder(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button + 2),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppTextStyles.bodyFamily,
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
          backgroundColor: isDark
              ? AppColors.surfacePurpleHigh.withValues(alpha: 0.55)
              : null,
          minimumSize: const Size(64, AppSizes.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm + 4,
          ),
          textStyle: textTheme.labelLarge,
          side: BorderSide(color: scheme.outlineVariant, width: 1.4),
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
        color: isDark
            ? AppColors.surfacePurple.withValues(alpha: 0.94)
            : scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: isDark ? 6 : 0,
        shadowColor: const Color(0x8807040F),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card + 2),
          side: cardBorder,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark
            ? AppColors.surfacePurpleHigh.withValues(alpha: 0.85)
            : scheme.surfaceContainerHigh,
        selectedColor: AppColors.electricPurple.withValues(alpha: 0.34),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        labelStyle: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark
            ? AppColors.surfacePurpleHigh
            : scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card + 6),
          side: BorderSide(
            color: AppColors.electricPurple.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark
            ? const Color(0xFF1A112D)
            : scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.outlineBright,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet + 4),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? AppColors.midnightDeep.withValues(alpha: 0.85)
            : scheme.surfaceContainer,
        hintStyle: AppTextStyles.body.copyWith(color: scheme.onSurfaceVariant),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: inputBorder(scheme.outline),
        enabledBorder: inputBorder(scheme.outlineVariant),
        disabledBorder: inputBorder(scheme.outline.withValues(alpha: 0.4)),
        focusedBorder: inputBorder(AppColors.lime, 2.0),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, 2.0),
        errorStyle: AppTextStyles.caption.copyWith(color: scheme.error),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfacePurpleBright,
        contentTextStyle: AppTextStyles.body.copyWith(
          color: AppColors.warmCream,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button + 2),
          side: BorderSide(color: AppColors.lime.withValues(alpha: 0.65)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outline.withValues(alpha: 0.65),
        thickness: 1,
      ),
    );
  }
}
