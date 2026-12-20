import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'repairit_tokens.dart';

/// Offline-safe typography scale built exclusively on bundled `.ttf` weights
/// (`w400` Regular, `w500` Medium, `w700` Bold) for `Plus Jakarta Sans` and
/// `IBM Plex Mono`.
///
/// Strictly avoids `FontWeight.w600` because `assets/fonts/` bundles Regular,
/// Medium, and Bold static fonts with `GoogleFonts.config.allowRuntimeFetching
/// = false`.
class AppTypography {
  /// Creates a typography scale. Set [useGoogleFonts] to `false` in widget
  /// tests so tests run deterministically without font asset loading.
  const AppTypography({required this.useGoogleFonts});

  /// Whether to resolve styles via bundled `package:google_fonts` assets.
  final bool useGoogleFonts;

  static const List<FontFeature> _tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static const RepairItTokens _t = RepairItTokens.light;

  TextStyle _ui({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    double letterSpacing = 0.0,
    Color? color,
    List<FontFeature>? fontFeatures,
  }) {
    final ink = color ?? _t.inkPrimary;
    if (useGoogleFonts) {
      return GoogleFonts.plusJakartaSans(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
        color: ink,
        fontFeatures: fontFeatures,
      );
    }
    return TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: ink,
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
    final ink = color ?? _t.inkPrimary;
    if (useGoogleFonts) {
      return GoogleFonts.ibmPlexMono(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
        color: ink,
        fontFeatures: _tabular,
      );
    }
    return TextStyle(
      fontFamily: 'IBM Plex Mono',
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: ink,
      fontFeatures: _tabular,
    );
  }

  /// `32sp IBM Plex Mono w700` — countdown timer and hero PKR saved figure.
  TextStyle get metricDisplay => _mono(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.12,
        letterSpacing: -0.5,
      );

  /// `25sp Plus Jakarta Sans w700` — editorial screen display header.
  TextStyle get screenDisplay => _ui(
        fontSize: 25,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.4,
      );

  /// `22sp Plus Jakarta Sans w700` — pushed screen titles and Hard Safety Stop.
  TextStyle get screenTitle => _ui(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.20,
        letterSpacing: -0.3,
      );

  /// `17sp Plus Jakarta Sans w700` — section titles, card headlines, questions.
  TextStyle get sectionHeading => _ui(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: -0.2,
      );

  /// `15.5sp Plus Jakarta Sans w700` — dense row titles and primary CTAs.
  TextStyle get cardTitle => _ui(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        height: 1.28,
        letterSpacing: -0.15,
      );

  /// `14.5sp Plus Jakarta Sans w400` — primary left-aligned body instructions.
  TextStyle get body => _ui(
        fontSize: 14.5,
        fontWeight: FontWeight.w400,
        height: 1.48,
      );

  /// `14sp Plus Jakarta Sans w400` — secondary descriptions, hints, notes.
  TextStyle get bodyCompact => _ui(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.44,
        color: _t.inkSecondary,
      );

  /// `14sp Plus Jakarta Sans w700` — interactive chip/button emphasis.
  TextStyle get bodyCompactBold => _ui(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 1.35,
      );

  /// `14sp IBM Plex Mono w500` — inline PKR ranges and numeric values.
  TextStyle get monoData => _mono(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.35,
      );

  /// `14sp IBM Plex Mono w700` — error code labels, match %, key telemetry.
  TextStyle get monoDataBold => _mono(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 1.35,
      );

  /// `11sp Plus Jakarta Sans w700` — uppercase technical eyebrow (`+0.6` track).
  TextStyle get eyebrow => _ui(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.25,
        letterSpacing: 0.6,
        color: _t.inkMuted,
        fontFeatures: _tabular,
      );

  /// `11sp Plus Jakarta Sans w500` — inactive bottom nav labels.
  TextStyle get navLabel => _ui(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.20,
        color: _t.inkMuted,
      );

  /// `11sp Plus Jakarta Sans w700` — active bottom nav labels.
  TextStyle get navLabelActive => _ui(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        height: 1.20,
        color: _t.accent,
      );

  /// `12sp Plus Jakarta Sans w500` — muted metadata and timestamps.
  TextStyle get label => _ui(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.30,
        color: _t.inkMuted,
        fontFeatures: _tabular,
      );

  /// `12sp Plus Jakarta Sans w700` — status badges and emphasized labels.
  TextStyle get labelBold => _ui(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 1.30,
        fontFeatures: _tabular,
      );

  /// `12sp IBM Plex Mono w500` — secondary counters, duration, voltage specs.
  TextStyle get monoCaption => _mono(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.30,
        color: _t.inkSecondary,
      );

  /// `12sp IBM Plex Mono w700` — emphasized badge codes and counts.
  TextStyle get monoCaptionBold => _mono(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        height: 1.30,
      );

  /// Explicit [TextTheme] mapped strictly to bundled `w400` / `w500` / `w700`.
  TextTheme get textTheme => TextTheme(
        displayLarge: metricDisplay,
        displayMedium: screenDisplay,
        displaySmall: screenTitle,
        headlineLarge: screenDisplay,
        headlineMedium: screenTitle,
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
