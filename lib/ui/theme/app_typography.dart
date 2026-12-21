import 'package:flutter/material.dart';

import 'repairit_tokens.dart';

/// Offline-first typography pairing bundled statically in `assets/fonts/`:
/// - Headings / Display: `BricolageGrotesque` (`w600`, `w700`)
/// - Body & Controls: `DMSans` (`w400`, `w500`, `w600`, `w700`)
/// - Error Codes, Timers & Step Counts: `JetBrainsMono` (`w500`, `w700`) with
///   [FontFeature.tabularFigures]
///
/// Colors are read dynamically from [tokens] so Light and Dark Mode always
/// maintain WCAG AA/AAA contrast.
class AppTypography {
  /// Creates a typography scale bound to [tokens]. Set [useGoogleFonts] to
  /// `false` in widget tests to use Flutter's deterministic test font.
  const AppTypography({
    required this.useGoogleFonts,
    this.tokens = RepairItTokens.light,
  });

  /// When `true`, resolves styles to the bundled custom font families declared
  /// in `pubspec.yaml`. When `false` (in widget tests), uses default font.
  final bool useGoogleFonts;

  /// Active palette tokens supplying Light/Dark ink colors.
  final RepairItTokens tokens;

  static const List<FontFeature> _tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  TextStyle _display({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    double letterSpacing = 0.0,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: useGoogleFonts ? 'BricolageGrotesque' : null,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? tokens.inkPrimary,
    );
  }

  TextStyle _ui({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    double letterSpacing = 0.0,
    Color? color,
    List<FontFeature>? fontFeatures,
  }) {
    return TextStyle(
      fontFamily: useGoogleFonts ? 'DMSans' : null,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? tokens.inkPrimary,
      fontFeatures: fontFeatures,
    );
  }

  TextStyle _mono({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    double letterSpacing = 0.0,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: useGoogleFonts ? 'JetBrainsMono' : null,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? tokens.inkPrimary,
      fontFeatures: _tabular,
    );
  }

  /// `30sp JetBrains Mono w500` — countdown timers and PKR savings hero.
  TextStyle get metricDisplay => _mono(
        fontSize: 30,
        fontWeight: FontWeight.w500,
        height: 1.15,
        letterSpacing: -0.4,
      );

  /// `26sp Bricolage Grotesque w700` — top-level M3 `headlineMedium`.
  TextStyle get screenDisplay => _display(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        height: 1.16,
        letterSpacing: -0.4,
      );

  /// `21sp Bricolage Grotesque w700` — M3 `titleLarge` headlines & focus steps.
  TextStyle get screenTitle => _display(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        height: 1.22,
        letterSpacing: -0.25,
      );

  /// `17.5sp Bricolage Grotesque w600` — section titles (`titleMedium`).
  TextStyle get sectionHeading => _display(
        fontSize: 17.5,
        fontWeight: FontWeight.w600,
        height: 1.26,
        letterSpacing: -0.2,
      );

  /// `15.5sp DM Sans w600` — row titles and primary pill CTAs.
  TextStyle get cardTitle => _ui(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        height: 1.28,
        letterSpacing: -0.1,
      );

  /// `15sp DM Sans w400` — primary readable instructions (`bodyLarge`).
  TextStyle get body => _ui(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.50,
      );

  /// `14sp DM Sans w400` — secondary descriptions (`bodyMedium`).
  TextStyle get bodyCompact => _ui(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: tokens.inkSecondary,
      );

  /// `14sp DM Sans w600` — interactive chip/button emphasis (`labelLarge`).
  TextStyle get bodyCompactBold => _ui(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.35,
      );

  /// `14sp JetBrains Mono w500` — error codes and tabular numeric fields.
  TextStyle get monoData => _mono(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.35,
      );

  /// `14sp JetBrains Mono w500` — emphasized error codes and numeric values.
  TextStyle get monoDataBold => _mono(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.35,
      );

  /// `12sp DM Sans w600` — calm human section sub-label with tabular figures.
  TextStyle get eyebrow => _ui(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: 0.1,
        color: tokens.inkMuted,
        fontFeatures: _tabular,
      );

  /// `12sp DM Sans w500` — inactive bottom nav labels.
  TextStyle get navLabel => _ui(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.20,
        color: tokens.dockInactive,
      );

  /// `12sp DM Sans w600` — active bottom nav labels.
  TextStyle get navLabelActive => _ui(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.20,
        color: tokens.onAccentWash,
      );

  /// `12.5sp DM Sans w400` — muted metadata and inline helper text.
  TextStyle get label => _ui(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: tokens.inkMuted,
        fontFeatures: _tabular,
      );

  /// `12.5sp DM Sans w600` — status pills and emphasized labels.
  TextStyle get labelBold => _ui(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.30,
        fontFeatures: _tabular,
      );

  /// `12sp JetBrains Mono w500` — secondary counters, duration, error codes.
  TextStyle get monoCaption => _mono(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.30,
        color: tokens.inkSecondary,
      );

  /// `12sp JetBrains Mono w500` — badge codes and compact tabular counters.
  TextStyle get monoCaptionBold => _mono(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.30,
      );

  /// Explicit Material 3 [TextTheme] mapped to bundled static fonts.
  TextTheme get textTheme => TextTheme(
        displayLarge: metricDisplay,
        displayMedium: screenDisplay,
        displaySmall: screenTitle,
        headlineLarge: screenDisplay,
        headlineMedium: screenDisplay,
        headlineSmall: sectionHeading,
        titleLarge: screenTitle,
        titleMedium: sectionHeading,
        titleSmall: bodyCompactBold,
        bodyLarge: body,
        bodyMedium: bodyCompact,
        bodySmall: label,
        labelLarge: bodyCompactBold,
        labelMedium: labelBold,
        labelSmall: label,
      );
}
