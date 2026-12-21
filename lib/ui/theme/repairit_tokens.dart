import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Single source of truth for RepairIt's calm, daylight-friendly eye-comfort
/// palette: Soft Mist (`#F3F5F8`), Soft Crisp White (`#FAFBFD`), Workshop
/// Cobalt (`#2B6CB0`), Deep Slate Charcoal (`#1E2631`), and Midnight Slate
/// (`#1F2937`). Zero pure `#000000`, zero harsh neon blue.
///
/// Wired into [ThemeData.extensions] via [AppTheme.light] and read anywhere via
/// `context.tokens`.
@immutable
class RepairItTokens extends ThemeExtension<RepairItTokens> {
  /// Creates an immutable token bundle.
  const RepairItTokens({
    required this.canvas,
    required this.surface,
    required this.navBar,
    required this.surfaceRecessed,
    required this.surfacePressed,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.hairline,
    required this.borderInteractive,
    required this.ambientShadowColor,
    required this.accent,
    required this.accentPressed,
    required this.accentEdge,
    required this.carbonEdge,
    required this.onAccent,
    required this.accentWash,
    required this.accentBorder,
    required this.instrumentSurface,
    required this.instrumentWell,
    required this.instrumentInkPrimary,
    required this.instrumentInkMuted,
    required this.instrumentBorder,
    required this.dockInactive,
    required this.danger,
    required this.dangerWash,
    required this.dangerBorder,
    required this.caution,
    required this.cautionWash,
    required this.cautionBorder,
    required this.safe,
    required this.safeWash,
    required this.safeBorder,
    required this.radiusCard,
    required this.radiusControl,
    required this.radiusButton,
    required this.radiusSheet,
  });

  /// Canonical eye-comfort palette for RepairIt.
  static const RepairItTokens light = RepairItTokens(
    // Soft Mist Daylight Canvas
    canvas: Color(0xFFF3F5F8),
    // Soft Crisp White Card Surface
    surface: Color(0xFFFAFBFD),
    // Soft Midnight Slate Floating Dock
    navBar: Color(0xFF1F2937),
    surfaceRecessed: Color(0xFFEAEFF5),
    surfacePressed: Color(0xFFDFE6F0),
    // Soft Slate Ink Hierarchy
    inkPrimary: Color(0xFF1E2631),
    inkSecondary: Color(0xFF556274),
    inkMuted: Color(0xFF8693A5),
    // Whisper-Light Borders & Gentle Diffuse Elevation
    hairline: Color(0xFFDCE3EC),
    borderInteractive: Color(0xFFB8C6D8),
    ambientShadowColor: Color(0x0D1E2631),
    // Calmed Workshop Cobalt Accent
    accent: Color(0xFF2B6CB0),
    accentPressed: Color(0xFF22558C),
    accentEdge: Color(0xFF1D4B7A),
    carbonEdge: Color(0xFF141B24),
    onAccent: Color(0xFFFFFFFF),
    accentWash: Color(0xFFEBF3FC),
    accentBorder: Color(0xFFC7DCF7),
    // Soft Midnight Slate Surfaces (dock / active timer / savings hero)
    instrumentSurface: Color(0xFF1F2937),
    instrumentWell: Color(0xFF283546),
    instrumentInkPrimary: Color(0xFFF8FAFC),
    instrumentInkMuted: Color(0xFF94A3B8),
    instrumentBorder: Color(0xFF334155),
    dockInactive: Color(0xFF94A3B8),
    // Gentle Semantic Tints
    danger: Color(0xFFC53030),
    dangerWash: Color(0xFFFDECEC),
    dangerBorder: Color(0xFFF5B8B8),
    caution: Color(0xFF9A6310),
    cautionWash: Color(0xFFFEF5E4),
    cautionBorder: Color(0xFFF3D59B),
    safe: Color(0xFF1E7A56),
    safeWash: Color(0xFFE7F6EF),
    safeBorder: Color(0xFFB5E2CE),
    // Soft Concentric Geometry Radii
    radiusCard: 16.0,
    radiusControl: 10.0,
    radiusButton: 14.0,
    radiusSheet: 22.0,
  );

  /// Soft mist scaffold canvas (`#F3F5F8`).
  final Color canvas;

  /// Soft crisp white elevated card surface (`#FAFBFD`).
  final Color surface;

  /// Midnight slate floating dock surface (`#1F2937`).
  final Color navBar;

  /// Subtle recessed surface for inactive chips/wells (`#EAEFF5`).
  final Color surfaceRecessed;

  /// Pressed neutral surface (`#DFE6F0`).
  final Color surfacePressed;

  /// Deep slate charcoal primary ink (`#1E2631`).
  final Color inkPrimary;

  /// Calm slate secondary ink (`#556274`).
  final Color inkSecondary;

  /// Muted metadata ink (`#8693A5`).
  final Color inkMuted;

  /// Whisper-light `1px` resting border (`#DCE3EC`).
  final Color hairline;

  /// Soft interactive slate border (`#B8C6D8`).
  final Color borderInteractive;

  /// Gentle diffuse card shadow color (`Color(0x0D1E2631)`).
  final Color ambientShadowColor;

  /// Calmed Workshop Cobalt accent (`#2B6CB0`).
  final Color accent;

  /// Pressed Workshop Cobalt fill (`#22558C`).
  final Color accentPressed;

  /// Subtle `2.5px` tonal bottom lip on cobalt buttons (`#1D4B7A`).
  final Color accentEdge;

  /// Subtle `2.5px` tonal bottom lip on slate buttons (`#141B24`).
  final Color carbonEdge;

  /// Foreground ink on primary/slate buttons (`#FFFFFF`).
  final Color onAccent;

  /// Gentle sky highlight tint (`#EBF3FC`).
  final Color accentWash;

  /// Soft cobalt border (`#C7DCF7`).
  final Color accentBorder;

  /// Midnight slate focal card / timer well / viewfinder (`#1F2937`).
  final Color instrumentSurface;

  /// Slightly lighter slate well inside midnight slate blocks (`#283546`).
  final Color instrumentWell;

  /// Soft white ink on midnight slate blocks (`#F8FAFC`).
  final Color instrumentInkPrimary;

  /// Muted cool slate ink on midnight slate blocks (`#94A3B8`).
  final Color instrumentInkMuted;

  /// Soft dark divider border (`#334155`).
  final Color instrumentBorder;

  /// Inactive icon/label color on the floating midnight slate dock (`#94A3B8`).
  final Color dockInactive;

  /// High-contrast safety stop crimson (`#C53030`).
  final Color danger;

  /// Soft danger wash (`#FDECEC`).
  final Color dangerWash;

  /// Soft danger border (`#F5B8B8`).
  final Color dangerBorder;

  /// Warm amber caution ink (`#9A6310`).
  final Color caution;

  /// Gentle caution wash (`#FEF5E4`).
  final Color cautionWash;

  /// Soft caution border (`#F3D59B`).
  final Color cautionBorder;

  /// Calm sage green safe ink (`#1E7A56`).
  final Color safe;

  /// Gentle safe wash (`#E7F6EF`).
  final Color safeWash;

  /// Soft safe border (`#B5E2CE`).
  final Color safeBorder;

  /// Outer card corner radius (`16px`).
  final double radiusCard;

  /// Inner control/chip radius (`10px`).
  final double radiusControl;

  /// Standalone button radius (`14px`).
  final double radiusButton;

  /// Modal bottom sheet top corner radius (`22px`).
  final double radiusSheet;

  /// Soft diffuse elevation shadow for resting elevated cards.
  List<BoxShadow> get ambientShadow => <BoxShadow>[
        BoxShadow(
          color: ambientShadowColor,
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  @override
  RepairItTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? navBar,
    Color? surfaceRecessed,
    Color? surfacePressed,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkMuted,
    Color? hairline,
    Color? borderInteractive,
    Color? ambientShadowColor,
    Color? accent,
    Color? accentPressed,
    Color? accentEdge,
    Color? carbonEdge,
    Color? onAccent,
    Color? accentWash,
    Color? accentBorder,
    Color? instrumentSurface,
    Color? instrumentWell,
    Color? instrumentInkPrimary,
    Color? instrumentInkMuted,
    Color? instrumentBorder,
    Color? dockInactive,
    Color? danger,
    Color? dangerWash,
    Color? dangerBorder,
    Color? caution,
    Color? cautionWash,
    Color? cautionBorder,
    Color? safe,
    Color? safeWash,
    Color? safeBorder,
    double? radiusCard,
    double? radiusControl,
    double? radiusButton,
    double? radiusSheet,
  }) {
    return RepairItTokens(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      navBar: navBar ?? this.navBar,
      surfaceRecessed: surfaceRecessed ?? this.surfaceRecessed,
      surfacePressed: surfacePressed ?? this.surfacePressed,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      hairline: hairline ?? this.hairline,
      borderInteractive: borderInteractive ?? this.borderInteractive,
      ambientShadowColor: ambientShadowColor ?? this.ambientShadowColor,
      accent: accent ?? this.accent,
      accentPressed: accentPressed ?? this.accentPressed,
      accentEdge: accentEdge ?? this.accentEdge,
      carbonEdge: carbonEdge ?? this.carbonEdge,
      onAccent: onAccent ?? this.onAccent,
      accentWash: accentWash ?? this.accentWash,
      accentBorder: accentBorder ?? this.accentBorder,
      instrumentSurface: instrumentSurface ?? this.instrumentSurface,
      instrumentWell: instrumentWell ?? this.instrumentWell,
      instrumentInkPrimary: instrumentInkPrimary ?? this.instrumentInkPrimary,
      instrumentInkMuted: instrumentInkMuted ?? this.instrumentInkMuted,
      instrumentBorder: instrumentBorder ?? this.instrumentBorder,
      dockInactive: dockInactive ?? this.dockInactive,
      danger: danger ?? this.danger,
      dangerWash: dangerWash ?? this.dangerWash,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      caution: caution ?? this.caution,
      cautionWash: cautionWash ?? this.cautionWash,
      cautionBorder: cautionBorder ?? this.cautionBorder,
      safe: safe ?? this.safe,
      safeWash: safeWash ?? this.safeWash,
      safeBorder: safeBorder ?? this.safeBorder,
      radiusCard: radiusCard ?? this.radiusCard,
      radiusControl: radiusControl ?? this.radiusControl,
      radiusButton: radiusButton ?? this.radiusButton,
      radiusSheet: radiusSheet ?? this.radiusSheet,
    );
  }

  @override
  RepairItTokens lerp(ThemeExtension<RepairItTokens>? other, double t) {
    if (other is! RepairItTokens) return this;
    return RepairItTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      navBar: Color.lerp(navBar, other.navBar, t)!,
      surfaceRecessed: Color.lerp(surfaceRecessed, other.surfaceRecessed, t)!,
      surfacePressed: Color.lerp(surfacePressed, other.surfacePressed, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      borderInteractive:
          Color.lerp(borderInteractive, other.borderInteractive, t)!,
      ambientShadowColor:
          Color.lerp(ambientShadowColor, other.ambientShadowColor, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentPressed: Color.lerp(accentPressed, other.accentPressed, t)!,
      accentEdge: Color.lerp(accentEdge, other.accentEdge, t)!,
      carbonEdge: Color.lerp(carbonEdge, other.carbonEdge, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentWash: Color.lerp(accentWash, other.accentWash, t)!,
      accentBorder: Color.lerp(accentBorder, other.accentBorder, t)!,
      instrumentSurface:
          Color.lerp(instrumentSurface, other.instrumentSurface, t)!,
      instrumentWell: Color.lerp(instrumentWell, other.instrumentWell, t)!,
      instrumentInkPrimary:
          Color.lerp(instrumentInkPrimary, other.instrumentInkPrimary, t)!,
      instrumentInkMuted:
          Color.lerp(instrumentInkMuted, other.instrumentInkMuted, t)!,
      instrumentBorder:
          Color.lerp(instrumentBorder, other.instrumentBorder, t)!,
      dockInactive: Color.lerp(dockInactive, other.dockInactive, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerWash: Color.lerp(dangerWash, other.dangerWash, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      caution: Color.lerp(caution, other.caution, t)!,
      cautionWash: Color.lerp(cautionWash, other.cautionWash, t)!,
      cautionBorder: Color.lerp(cautionBorder, other.cautionBorder, t)!,
      safe: Color.lerp(safe, other.safe, t)!,
      safeWash: Color.lerp(safeWash, other.safeWash, t)!,
      safeBorder: Color.lerp(safeBorder, other.safeBorder, t)!,
      radiusCard: lerpDouble(radiusCard, other.radiusCard, t)!,
      radiusControl: lerpDouble(radiusControl, other.radiusControl, t)!,
      radiusButton: lerpDouble(radiusButton, other.radiusButton, t)!,
      radiusSheet: lerpDouble(radiusSheet, other.radiusSheet, t)!,
    );
  }
}

/// Concise context accessor for [RepairItTokens].
extension RepairItTokensContext on BuildContext {
  /// Active [RepairItTokens] bound in [ThemeData.extensions].
  RepairItTokens get tokens =>
      Theme.of(this).extension<RepairItTokens>() ?? RepairItTokens.light;
}
