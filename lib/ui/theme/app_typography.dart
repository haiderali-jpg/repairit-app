import 'package:flutter/material.dart';

import 'repairit_tokens.dart';

/// Offline-first human-crafted typography pairing bundled in `assets/fonts/`:
/// - Headings / Display: `BricolageGrotesque` (`w600`, `w700`)
/// - Body & Controls: `DMSans` (`w400`, `w500`, `w600`, `w700`)
/// - Error Codes & Timers only: `JetBrainsMono` (`w500`, `w700`) with
///   [FontFeature.tabularFigures]
///
/// Zero runtime network fetching and zero `google_fonts` dependency.
class AppTypography {
  /// Creates a typography scale. Set [useGoogleFonts] to `false` in widget
  /// tests so Flutter's deterministic Ahem test font is used cleanly.
  const AppTypography({required this.useGoogleFonts});

  /// When `true`, resolves styles to the bundled custom font families declared
  /// in `pubspec.yaml`. When `false` (in widget tests), uses default font.
  final bool useGoogleFonts;

  static const List<FontFeature> _tabular = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static const RepairItTokens _t = RepairItTokens.light;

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
      color: color ?? _t.inkPrimary,
    );
  }

  TextStyle _ui({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    double letterSpacing = 0.0,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: useGoogleFonts ? 'DMSans' : null,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? _t.inkPrimary,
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
      color: color ?? _t.inkPrimary,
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

  /// `26sp Bricolage Grotesque w700` — top-level human screen headings.
  TextStyle get screenDisplay => _display(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.5,
      );

  /// `21sp Bricolage Grotesque w700` — card headlines, pushed titles, safety stop.
  TextStyle get screenTitle => _display(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        height: 1.20,
        letterSpacing: -0.3,
      );

  /// `17.5sp Bricolage Grotesque w600` — section titles and diagnostic prompts.
  TextStyle get sectionHeading => _display(
        fontSize: 17.5,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.2,
      );

  /// `15.5sp DM Sans w600` — row titles and primary CTAs.
  TextStyle get cardTitle => _ui(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        height: 1.28,
        letterSpacing: -0.1,
      );

  /// `14.5sp DM Sans w400` — primary left-aligned step instructions.
  TextStyle get body => _ui(
        fontSize: 14.5,
        fontWeight: FontWeight.w400,
        height: 1.50,
      );

  /// `14sp DM Sans w400` — secondary descriptions, hints, notes.
  TextStyle get bodyCompact => _ui(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: _t.inkSecondary,
      );

  /// `14sp DM Sans w600` — interactive chip/button emphasis.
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

  /// `12sp DM Sans w600` — calm human section sub-label.
  TextStyle get eyebrow => _ui(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: 0.15,
        color: _t.inkMuted,
      );

  /// `11.5sp DM Sans w500` — inactive bottom nav labels.
  TextStyle get navLabel => _ui(
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        height: 1.20,
        color: _t.inkMuted,
      );

  /// `11.5sp DM Sans w600` — active bottom nav labels.
  TextStyle get navLabelActive => _ui(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        height: 1.20,
        color: _t.accent,
      );

  /// `12.5sp DM Sans w400` — muted metadata and inline helper text.
  TextStyle get label => _ui(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: _t.inkMuted,
      );

  /// `12.5sp DM Sans w600` — status badges and emphasized labels.
  TextStyle get labelBold => _ui(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.30,
      );

  /// `12sp JetBrains Mono w500` — secondary counters, duration, error codes.
  TextStyle get monoCaption => _mono(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.30,
        color: _t.inkSecondary,
      );

  /// `12sp JetBrains Mono w500` — badge codes and compact tabular counters.
  TextStyle get monoCaptionBold => _mono(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.30,
      );

  /// Explicit [TextTheme] mapped to bundled `BricolageGrotesque` + `DMSans`.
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
