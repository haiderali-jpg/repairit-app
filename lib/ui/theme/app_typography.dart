import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography tokens locked to the 5-size scale `{12, 14, 16, 22, 32}` and
/// weights `w500` / `w700` only from `DESIGN.md`.
///
/// Uses `Plus Jakarta Sans` for UI copy and `IBM Plex Mono` with tabular
/// figures for codes, PKR ranges, match %, timer, and counts.
class AppTypography {
  /// Creates a typography set. Set [useGoogleFonts] to `false` only in unit /
  /// widget tests when static `.ttf` binaries are not yet placed locally.
  const AppTypography({required this.useGoogleFonts});

  /// Whether to resolve styles via `package:google_fonts`.
  final bool useGoogleFonts;

  static const List<FontFeature> _tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  TextStyle _ui({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    Color color = AppColors.inkPrimary,
  }) {
    if (useGoogleFonts) {
      return GoogleFonts.plusJakartaSans(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        color: color,
      );
    }
    return TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      color: color,
    );
  }

  TextStyle _mono({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    Color color = AppColors.inkPrimary,
  }) {
    if (useGoogleFonts) {
      return GoogleFonts.ibmPlexMono(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        color: color,
        fontFeatures: _tabular,
      );
    }
    return TextStyle(
      fontFamily: 'IBM Plex Mono',
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      color: color,
      fontFeatures: _tabular,
    );
  }

  /// `32px IBM Plex Mono w700` — countdown timer and hero PKR saved figure.
  TextStyle get metricDisplay =>
      _mono(fontSize: 32, fontWeight: FontWeight.w700, height: 1.15);

  /// `22px Plus Jakarta Sans w700` — screen titles and Hard Safety Stop title.
  TextStyle get screenTitle =>
      _ui(fontSize: 22, fontWeight: FontWeight.w700, height: 1.25);

  /// `16px Plus Jakarta Sans w700` — section titles, guide titles, questions.
  TextStyle get sectionHeading =>
      _ui(fontSize: 16, fontWeight: FontWeight.w700, height: 1.35);

  /// `16px Plus Jakarta Sans w500` — repair instructions, body copy, inputs.
  TextStyle get body =>
      _ui(fontSize: 16, fontWeight: FontWeight.w500, height: 1.45);

  /// `14px Plus Jakarta Sans w500` — secondary copy, chips, hints.
  TextStyle get bodyCompact => _ui(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.40,
        color: AppColors.inkSecondary,
      );

  /// `14px Plus Jakarta Sans w700` — outlined buttons, selected chips.
  TextStyle get bodyCompactBold =>
      _ui(fontSize: 14, fontWeight: FontWeight.w700, height: 1.40);

  /// `14px IBM Plex Mono w500` — inline PKR ranges and numeric data.
  TextStyle get monoData =>
      _mono(fontSize: 14, fontWeight: FontWeight.w500, height: 1.35);

  /// `14px IBM Plex Mono w700` — error code labels and match %.
  TextStyle get monoDataBold =>
      _mono(fontSize: 14, fontWeight: FontWeight.w700, height: 1.35);

  /// `12px Plus Jakarta Sans w500` — inactive nav labels, timestamps.
  TextStyle get label => _ui(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.30,
        color: AppColors.inkMuted,
      );

  /// `12px Plus Jakarta Sans w700` — active nav labels, skill/status badges.
  TextStyle get labelBold =>
      _ui(fontSize: 12, fontWeight: FontWeight.w700, height: 1.30);

  /// `12px IBM Plex Mono w500` — secondary counters.
  TextStyle get monoCaption => _mono(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.30,
        color: AppColors.inkSecondary,
      );

  /// `12px IBM Plex Mono w700` — emphasized badge codes and counts.
  TextStyle get monoCaptionBold =>
      _mono(fontSize: 12, fontWeight: FontWeight.w700, height: 1.30);

  /// Explicit [TextTheme] binding every slot to `w500` or `w700` so Material
  /// widgets never request an unbundled `w400` font lookup offline.
  TextTheme get textTheme => TextTheme(
        displayLarge: metricDisplay,
        displayMedium: metricDisplay,
        displaySmall: screenTitle,
        headlineLarge: screenTitle,
        headlineMedium: screenTitle,
        headlineSmall: screenTitle,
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
