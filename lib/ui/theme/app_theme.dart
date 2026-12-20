import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_spacing.dart';
import 'app_typography.dart';
import 'repairit_tokens.dart';

/// High-contrast Electric Orange, Carbon Black, and Crisp White Material 3
/// theme wiring [RepairItTokens] with zero Material purple surface tints.
///
/// Avoids `ThemeData.cardTheme` / `dialogTheme` to remain compatible across
/// Flutter 3.22 through 3.35+ without `CardTheme` vs `CardThemeData` conflicts.
abstract final class AppTheme {
  /// Standard finite micro-transition duration (`180ms`).
  static const Duration fadeDuration = Duration(milliseconds: 180);

  /// Fast press/toggle micro-interaction duration (`80ms`).
  static const Duration pressDuration = Duration(milliseconds: 80);

  /// Edge-to-edge Android system bar style synced to the `#F3F4F6` canvas.
  static const SystemUiOverlayStyle systemUiOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFFF3F4F6),
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: Color(0xFFE5E7EB),
  );

  /// Returns the effective finite motion duration respecting `disableAnimations`.
  static Duration motionDuration(
    BuildContext context, [
    Duration base = fadeDuration,
  ]) {
    return MediaQuery.of(context).disableAnimations ? Duration.zero : base;
  }

  /// Shared fast scale-and-fade route transition (`170ms` forward / `140ms`
  /// reverse, `Curves.easeOutCubic`, `scale: 0.97 -> 1.0`).
  static PageRoute<T> route<T>(WidgetBuilder builder) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 170),
      reverseTransitionDuration: const Duration(milliseconds: 140),
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (MediaQuery.of(context).disableAnimations) {
          return child;
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Builds the RepairIt light [ThemeData] with [RepairItTokens.light].
  static ThemeData light({bool useGoogleFonts = true}) {
    const t = RepairItTokens.light;
    final typography = AppTypography(useGoogleFonts: useGoogleFonts);

    final colorScheme = ColorScheme.light(
      primary: t.accent,
      onPrimary: t.onAccent,
      primaryContainer: t.accentWash,
      onPrimaryContainer: t.accent,
      secondary: t.inkPrimary,
      onSecondary: t.surface,
      secondaryContainer: t.surfaceRecessed,
      onSecondaryContainer: t.inkPrimary,
      error: t.danger,
      onError: t.onAccent,
      errorContainer: t.dangerWash,
      onErrorContainer: t.danger,
      surface: t.surface,
      onSurface: t.inkPrimary,
      surfaceContainerLowest: t.surface,
      surfaceContainerLow: t.canvas,
      surfaceContainer: t.canvas,
      surfaceContainerHigh: t.surfaceRecessed,
      surfaceContainerHighest: t.surfacePressed,
      onSurfaceVariant: t.inkSecondary,
      outline: t.borderInteractive,
      outlineVariant: t.hairline,
      surfaceTint: Colors.transparent,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(t.radiusButton),
      borderSide: BorderSide(color: t.hairline, width: 1.5),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      extensions: const <ThemeExtension<dynamic>>[RepairItTokens.light],
      scaffoldBackgroundColor: t.canvas,
      canvasColor: t.canvas,
      dividerColor: t.hairline,
      splashColor: t.accent.withValues(alpha: 0.08),
      highlightColor: t.inkPrimary.withValues(alpha: 0.04),
      textTheme: typography.textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: t.canvas,
        foregroundColor: t.inkPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        centerTitle: false,
        systemOverlayStyle: systemUiOverlayStyle,
        titleTextStyle: typography.sectionHeading.copyWith(
          fontSize: 18,
          color: t.inkPrimary,
        ),
        shape: Border(
          bottom: BorderSide(color: t.hairline, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: t.hairline,
        thickness: 1.5,
        space: 1.5,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        hintStyle: typography.bodyCompact.copyWith(color: t.inkMuted),
        labelStyle: typography.bodyCompact,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusButton),
          borderSide: BorderSide(color: t.borderInteractive, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusButton),
          borderSide: BorderSide(color: t.danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(t.radiusButton),
          borderSide: BorderSide(color: t.danger, width: 2.0),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return t.surfacePressed;
            }
            if (states.contains(WidgetState.pressed)) {
              return t.accentPressed;
            }
            return t.accent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return t.inkMuted;
            }
            return t.onAccent;
          }),
          overlayColor: WidgetStatePropertyAll<Color>(
            t.onAccent.withValues(alpha: 0.12),
          ),
          elevation: const WidgetStatePropertyAll<double>(0),
          shadowColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
          minimumSize: const WidgetStatePropertyAll<Size>(
            Size(AppSpacing.minTapTarget, AppSpacing.buttonHeight),
          ),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
          ),
          textStyle: WidgetStatePropertyAll<TextStyle>(
            typography.cardTitle.copyWith(color: t.onAccent),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(t.radiusButton),
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.pressed)) {
              return t.surfaceRecessed;
            }
            return t.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) {
              return t.inkMuted;
            }
            return t.inkPrimary;
          }),
          overlayColor: WidgetStatePropertyAll<Color>(
            t.inkPrimary.withValues(alpha: 0.05),
          ),
          side: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: t.borderInteractive, width: 1.5),
          ),
          elevation: const WidgetStatePropertyAll<double>(0),
          shadowColor: const WidgetStatePropertyAll<Color>(Colors.transparent),
          minimumSize: const WidgetStatePropertyAll<Size>(
            Size(AppSpacing.minTapTarget, AppSpacing.buttonHeight),
          ),
          padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
            EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
          ),
          textStyle: WidgetStatePropertyAll<TextStyle>(
            typography.bodyCompactBold.copyWith(color: t.inkPrimary),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(t.radiusButton),
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.accent,
          minimumSize: const Size(
            AppSpacing.minTapTarget,
            AppSpacing.minTapTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          textStyle: typography.bodyCompactBold,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.radiusControl),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return t.onAccent;
          return t.inkPrimary;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return t.accent;
          return t.surfaceRecessed;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return t.accent;
          return t.borderInteractive;
        }),
        trackOutlineWidth: const WidgetStatePropertyAll<double>(1.5),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.inkPrimary,
        contentTextStyle: typography.bodyCompact.copyWith(
          color: t.instrumentInkPrimary,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: t.accent,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radiusButton),
          side: BorderSide(color: t.instrumentBorder, width: 1.5),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(t.radiusSheet),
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

  /// Reads the nearest [AppTypography], falling back to test-safe styles.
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
  /// Active [AppTypography] scale.
  AppTypography get appText => AppTextScope.of(this);
}
