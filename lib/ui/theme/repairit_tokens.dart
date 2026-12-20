import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Single source of truth for RepairIt's Cobalt Blue (`#0175C2`), Deep Ink
/// (`#111318`), and Crisp White (`#FFFFFF`) hardware-tactile design tokens,
/// harmonized with the CI-generated Flutter Cobalt/Sky Blue launcher icon.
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

  /// Canonical Cobalt Blue / Deep Ink / Crisp White theme matching RepairIt's icon.
  static const RepairItTokens light = RepairItTokens(
    // Crisp Cool Light Gray Canvas
    canvas: Color(0xFFF4F5F7),
    // Pure White Elevated Surfaces
    surface: Color(0xFFFFFFFF),
    // Floating Deep Ink Bottom Dock
    navBar: Color(0xFF111318),
    surfaceRecessed: Color(0xFFE5E7EB),
    surfacePressed: Color(0xFFD1D5DB),
    // High-Contrast Deep Ink Typography
    inkPrimary: Color(0xFF111318),
    inkSecondary: Color(0xFF3F4550),
    inkMuted: Color(0xFF6B7280),
    // Sharp Structural Borders & Hard-Edged Offset Shadow
    hairline: Color(0xFFE2E6EC),
    borderInteractive: Color(0xFF111318),
    ambientShadowColor: Color(0x16111318),
    // Signature Cobalt Blue Action Accent (from app launcher icon)
    accent: Color(0xFF0175C2),
    accentPressed: Color(0xFF0166AB),
    accentEdge: Color(0xFF015CA0),
    carbonEdge: Color(0xFF05070A),
    onAccent: Color(0xFFFFFFFF),
    accentWash: Color(0xFFE8F4FC),
    accentBorder: Color(0xFF0175C2),
    // Deep Ink Hero / Timer Dial / Viewfinder Surfaces
    instrumentSurface: Color(0xFF111318),
    instrumentWell: Color(0xFF1B1F27),
    instrumentInkPrimary: Color(0xFFFFFFFF),
    instrumentInkMuted: Color(0xFF9CA3AF),
    instrumentBorder: Color(0xFF2B313D),
    dockInactive: Color(0xFF8B93A1),
    // Semantic Status Accents (Hard Safety Stop Crimson kept distinct from brand blue)
    danger: Color(0xFFDC2626),
    dangerWash: Color(0xFFFEF2F2),
    dangerBorder: Color(0xFFDC2626),
    caution: Color(0xFFB45309),
    cautionWash: Color(0xFFFEF3C7),
    cautionBorder: Color(0xFFF59E0B),
    safe: Color(0xFF15803D),
    safeWash: Color(0xFFECFDF3),
    safeBorder: Color(0xFF86EFAC),
    // Concentric Geometry Radii
    radiusCard: 16.0,
    radiusControl: 10.0,
    radiusButton: 12.0,
    radiusSheet: 20.0,
  );

  /// Crisp cool light gray scaffold canvas (`#F3F4F6`).
  final Color canvas;

  /// Pure white elevated card surface (`#FFFFFF`).
  final Color surface;

  /// Floating Carbon Black dock surface (`#111114`).
  final Color navBar;

  /// Recessed neutral surface for inactive chips/wells (`#E5E7EB`).
  final Color surfaceRecessed;

  /// Pressed neutral surface (`#D1D5DB`).
  final Color surfacePressed;

  /// Carbon Black primary ink (`#111114`).
  final Color inkPrimary;

  /// High-contrast secondary ink (`#3F3F46`).
  final Color inkSecondary;

  /// Muted metadata ink (`#71717A`).
  final Color inkMuted;

  /// Sharp resting card border (`#E5E7EB`).
  final Color hairline;

  /// Sharp active/selected card & control border (`#111114`).
  final Color borderInteractive;

  /// Hard-edged offset card shadow color (`Color(0x16111114)`).
  final Color ambientShadowColor;

  /// Signature Cobalt Blue accent (`#0175C2`).
  final Color accent;

  /// Pressed Cobalt Blue fill (`#0166AB`).
  final Color accentPressed;

  /// 4px physical bottom lip on Cobalt Blue buttons (`#015CA0`).
  final Color accentEdge;

  /// 4px physical bottom lip on Deep Ink buttons (`#05070A`).
  final Color carbonEdge;

  /// Foreground ink on primary/dark buttons (`#FFFFFF`).
  final Color onAccent;

  /// Soft Cobalt Blue highlight tint (`#E8F4FC`).
  final Color accentWash;

  /// High-contrast Cobalt Blue border (`#0175C2`).
  final Color accentBorder;

  /// Carbon Black focal card / timer dial / viewfinder background (`#111114`).
  final Color instrumentSurface;

  /// Recessed dark surface inside Carbon Black blocks (`#1A1A1F`).
  final Color instrumentWell;

  /// Primary white ink on Carbon Black blocks (`#FFFFFF`).
  final Color instrumentInkPrimary;

  /// Muted zinc ink on Carbon Black blocks (`#A1A1AA`).
  final Color instrumentInkMuted;

  /// Dark structural border (`#2C2C34`).
  final Color instrumentBorder;

  /// Inactive icon/label color on the floating Carbon Black dock (`#8E8E93`).
  final Color dockInactive;

  /// Deep crimson Hard Safety Stop ink and CTA (`#DC2626`).
  final Color danger;

  /// Hard Safety Stop wash (`#FEF2F2`).
  final Color dangerWash;

  /// Hard Safety Stop sharp border (`#DC2626`).
  final Color dangerBorder;

  /// Caution ink (`#B45309`).
  final Color caution;

  /// Caution wash (`#FEF3C7`).
  final Color cautionWash;

  /// Caution border (`#F59E0B`).
  final Color cautionBorder;

  /// Safe / completed semantic ink (`#15803D`).
  final Color safe;

  /// Safe wash (`#ECFDF3`).
  final Color safeWash;

  /// Safe border (`#86EFAC`).
  final Color safeBorder;

  /// Outer card corner radius (`16px`).
  final double radiusCard;

  /// Inner control/chip radius (`10px`).
  final double radiusControl;

  /// Standalone button radius (`12px`).
  final double radiusButton;

  /// Modal bottom sheet top corner radius (`20px`).
  final double radiusSheet;

  /// Crisp hard-edged tactile offset shadow for elevated cards.
  List<BoxShadow> get ambientShadow => <BoxShadow>[
        BoxShadow(
          color: ambientShadowColor,
          blurRadius: 0,
          offset: const Offset(0, 3),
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
