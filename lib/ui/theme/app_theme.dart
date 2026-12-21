import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/app_routes.dart';
import 'app_spacing.dart';
import 'app_typography.dart';
import 'repairit_tokens.dart';

/// Material 3 Light and Dark theme builder using RepairIt's locked Cobalt/Slate
/// tonal palette with zero Dynamic Color, `StadiumBorder` pill actions, soft
/// `22dp` cards, and edge-to-edge transparent Android system bars.
///
/// Avoids `ThemeData.cardTheme` / `dialogTheme` to remain compatible across
/// Flutter 3.22 through 3.35+.
abstract final class AppTheme {
  /// Standard deliberate finite transition duration (`340ms`).
  static const Duration fadeDuration = Duration(milliseconds: 340);

  /// Fast tactile press-down duration (`85ms`).
  static const Duration pressDuration = Duration(milliseconds: 85);

  /// Light edge-to-edge Android system bar style.
  static const SystemUiOverlayStyle systemUiOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: Colors.transparent,
  );

  /// Returns an edge-to-edge [SystemUiOverlayStyle] synced to [brightness].
  static SystemUiOverlayStyle systemUiOverlayStyleFor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    );
  }

  /// Returns the effective finite motion duration respecting `disableAnimations`.
  static Duration motionDuration(
    BuildContext context, [
    Duration base = fadeDuration,
  ]) {
    return MediaQuery.of(context).disableAnimations ? Duration.zero : base;
  }

  /// Standard horizontal slide-in push route ([SlideLeftRoute]).
  static PageRoute<T> route<T>(WidgetBuilder builder) {
    return SlideLeftRoute<T>(builder: builder);
  }

  /// Builds the RepairIt Material 3 Light [ThemeData].
  static ThemeData light({bool useGoogleFonts = true}) => _buildTheme(
        tokens: RepairItTokens.light,
        brightness: Brightness.light,
        useGoogleFonts: useGoogleFonts,
      );

  /// Builds the RepairIt Material 3 Dark [ThemeData].
  static ThemeData dark({bool useGoogleFonts = true}) => _buildTheme(
        tokens: RepairItTokens.dark,
        brightness: Brightness.dark,
        useGoogleFonts: useGoogleFonts,
      );

  static ThemeData _buildTheme({
    required RepairItTokens tokens,
    required Brightness brightness,
    required bool useGoogleFonts,
  }) {
    final t = tokens;
    final typography = AppTypography(
      useGoogleFonts: useGoogleFonts,
      tokens: t,
    );
    final overlay = systemUiOverlayStyleFor(brightness);

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: t.accent,
      onPrimary: t.onAccent,
      primaryContainer: t.accentWash,
      onPrimaryContainer: t.onAccentWash,
      secondary: t.inkPrimary,
      onSecondary: t.surface,
      secondaryContainer: t.surfaceRecessed,
      onSecondaryContainer: t.inkPrimary,
      error: t.danger,
      onError: const Color(0xFFFFFFFF),
      errorContainer: t.dangerWash,
      onErrorContainer: t.onDangerWash,
      surface: t.canvas,
      onSurface: t.inkPrimary,
      surfaceContainerLowest: t.surface,
      surfaceContainerLow: t.surface,
      surfaceContainer: t.surfaceContainer,
      surfaceContainerHigh: t.surfaceRecessed,
      surfaceContainerHighest: t.surfacePressed,
      onSurfaceVariant: t.inkSecondary,
      outline: t.borderInteractive,
      outlineVariant: t.hairline,
      surfaceTint: Colors.transparent,
    );

    final inputRadius = BorderRadius.circular(16.0);
    final restInputBorder = OutlineInputBorder(
      borderRadius: inputRadius,
      borderSide: BorderSide.none,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[t],
      scaffoldBackgroundColor: t.canvas,
      canvasColor: t.canvas,
      dividerColor: t.hairline,
      splashColor: t.accent.withValues(alpha: 0.10),
      highlightColor: t.inkPrimary.withValues(alpha: 0.05),
      textTheme: typography.textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: t.canvas,
        foregroundColor: t.inkPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        centerTitle: false,
        systemOverlayStyle: overlay,
        titleTextStyle: typography.sectionHeading.copyWith(color: t.inkPrimary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: t.navBar,
        surfaceTintColor: Colors.transparent,
        indicatorColor: t.accentWash,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: t.onAccentWash, size: 22);
          }
          return IconThemeData(color: t.dockInactive, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
          if (states.contains(WidgetState.selected)) {
            return typography.navLabelActive.copyWith(color: t.onAccentWash);
          }
          return typography.navLabel.copyWith(color: t.dockInactive);
        }),
      ),
      dividerTheme: DividerThemeData(
        color: t.hairline,
        thickness: 1.0,
        space: 1.0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        hintStyle: typography.bodyCompact.copyWith(color: t.inkMuted),
        labelStyle: typography.bodyCompact,
        border: restInputBorder,
        enabledBorder: restInputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: t.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: t.danger, width: 1.0),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: t.danger, width: 1.5),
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
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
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
            BorderSide(color: t.hairline, width: 1.0),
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
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.selected)) {
              return t.accentWash;
            }
            return t.surfaceContainer;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.selected)) {
              return t.onAccentWash;
            }
            return t.inkSecondary;
          }),
          side: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: t.hairline, width: 1.0),
          ),
          minimumSize: const WidgetStatePropertyAll<Size>(
            Size(AppSpacing.minTapTarget, AppSpacing.minTapTarget),
          ),
          shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
          textStyle: WidgetStatePropertyAll<TextStyle>(typography.labelBold),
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
          shape: const StadiumBorder(),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return t.onAccent;
          return t.inkSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return t.accent;
          return t.surfaceRecessed;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return t.accent;
          return t.borderInteractive;
        }),
        trackOutlineWidth: const WidgetStatePropertyAll<double>(1.0),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.instrumentSurface,
        contentTextStyle: typography.bodyCompact.copyWith(
          color: t.instrumentInkPrimary,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: const Color(0xFF93C5FD),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
          side: BorderSide(color: t.instrumentBorder, width: 1.0),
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

/// Exposes the active [AppTypography] configuration down the widget tree.
class AppTextScope extends InheritedWidget {
  /// Creates a typography scope.
  const AppTextScope({
    super.key,
    required this.typography,
    required super.child,
  });

  /// Base typography configuration (font toggle).
  final AppTypography typography;

  /// Reads an [AppTypography] synced dynamically to the nearest [RepairItTokens]
  /// so Light and Dark Mode ink colors are always accurate.
  static AppTypography of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppTextScope>();
    final useFonts = scope?.typography.useGoogleFonts ?? false;
    return AppTypography(
      useGoogleFonts: useFonts,
      tokens: context.tokens,
    );
  }

  @override
  bool updateShouldNotify(AppTextScope oldWidget) {
    return oldWidget.typography.useGoogleFonts != typography.useGoogleFonts;
  }
}

/// Helper extension so widgets read [AppTypography] concisely.
extension AppTypographyContext on BuildContext {
  /// Active [AppTypography] scale synced to current Light/Dark tokens.
  AppTypography get appText => AppTextScope.of(this);
}
