import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Daylight-first flat Material 3 light theme implementing `DESIGN.md`.
///
/// Strictly avoids `ThemeData.cardTheme` / `dialogTheme` to remain compatible
/// across Flutter 3.22 through 3.29+ without type conflicts.
abstract final class AppTheme {
  /// Duration for subtle opacity/content fades (`<= 200ms`).
  static const Duration fadeDuration = Duration(milliseconds: 180);

  /// Returns the effective fade duration respecting `disableAnimations`.
  static Duration motionDuration(BuildContext context) {
    return MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : fadeDuration;
  }

  /// Builds the RepairIt light [ThemeData].
  static ThemeData light({bool useGoogleFonts = true}) {
    final typography = AppTypography(useGoogleFonts: useGoogleFonts);

    final colorScheme = const ColorScheme.light(
      primary: AppColors.accent,
      onPrimary: AppColors.accentInk,
      secondary: AppColors.inkPrimary,
      onSecondary: AppColors.surface,
      error: AppColors.negative,
      onError: AppColors.accentInk,
      surface: AppColors.surface,
      onSurface: AppColors.inkPrimary,
      outline: AppColors.borderInteractive,
      outlineVariant: AppColors.divider,
    );

    final controlBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
      borderSide: const BorderSide(color: AppColors.borderInteractive),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.canvas,
      canvasColor: AppColors.canvas,
      dividerColor: AppColors.divider,
      textTheme: typography.textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: typography.screenTitle,
        shape: const Border(
          bottom: BorderSide(color: AppColors.divider),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        hintStyle: typography.bodyCompact.copyWith(color: AppColors.inkMuted),
        labelStyle: typography.bodyCompact,
        border: controlBorder,
        enabledBorder: controlBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: AppColors.negative),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: AppColors.negative, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.accentInk,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(AppSpacing.minTapTarget, AppSpacing.buttonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: typography.sectionHeading.copyWith(color: AppColors.accentInk),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.container),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.inkPrimary,
          elevation: 0,
          shadowColor: Colors.transparent,
          side: const BorderSide(color: AppColors.borderInteractive),
          minimumSize: const Size(AppSpacing.minTapTarget, AppSpacing.buttonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: typography.bodyCompactBold,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.container),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          minimumSize: const Size(AppSpacing.minTapTarget, AppSpacing.minTapTarget),
          textStyle: typography.bodyCompactBold,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.inkPrimary,
        contentTextStyle:
            typography.bodyCompact.copyWith(color: AppColors.surface),
        actionTextColor: AppColors.positiveTint,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.container),
          ),
        ),
      ),
    );
  }
}

/// Exposes the active [AppTypography] down the widget tree without string sniffing.
class AppTextScope extends InheritedWidget {
  /// Creates a typography scope.
  const AppTextScope({
    super.key,
    required this.typography,
    required super.child,
  });

  /// Active typography instance matching [AppTheme.light].
  final AppTypography typography;

  /// Reads the nearest [AppTypography], falling back to bundled fonts.
  static AppTypography of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppTextScope>();
    return scope?.typography ?? const AppTypography(useGoogleFonts: false);
  }

  @override
  bool updateShouldNotify(AppTextScope oldWidget) {
    return oldWidget.typography.useGoogleFonts != typography.useGoogleFonts;
  }
}

/// Helper extension so widgets read [AppTypography] concisely.
extension AppTypographyContext on BuildContext {
  /// Active [AppTypography] scale from `DESIGN.md`.
  AppTypography get appText => AppTextScope.of(this);
}
