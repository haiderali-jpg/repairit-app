import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Single source of truth for RepairIt's warm stone, paper, and botanical
/// emerald field-instrument design tokens.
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
    required this.onAccent,
    required this.accentWash,
    required this.accentBorder,
    required this.instrumentSurface,
    required this.instrumentWell,
    required this.instrumentInkPrimary,
    required this.instrumentInkMuted,
    required this.instrumentBorder,
    required this.danger,
    required this.dangerWash,
    required this.dangerBorder,
    required this.caution,
    required this.cautionWash,
    required this.cautionBorder,
    required this.radiusCard,
    required this.radiusControl,
    required this.radiusButton,
    required this.radiusSheet,
  });

  /// Canonical daylight field-instrument light theme tokens (60-30-10 palette).
  static const RepairItTokens light = RepairItTokens(
    // 60% Dominant Warm Paper Canvas
    canvas: Color(0xFFF6F4EE),
    // 30% Structured Warm Neutrals
    surface: Color(0xFFFFFFFF),
    navBar: Color(0xFFFAF9F5),
    surfaceRecessed: Color(0xFFECE8DF),
    surfacePressed: Color(0xFFE3DED3),
    inkPrimary: Color(0xFF161614),
    inkSecondary: Color(0xFF57554E),
    inkMuted: Color(0xFF7D7A71),
    hairline: Color(0x16161614),
    borderInteractive: Color(0x33161614),
    ambientShadowColor: Color(0x0A161614),
    // 10% Single Action Accent (Deep Botanical Emerald)
    accent: Color(0xFF14532D),
    accentPressed: Color(0xFF0F3F22),
    onAccent: Color(0xFFFAF9F5),
    accentWash: Color(0xFFE6F2EB),
    accentBorder: Color(0x3814532D),
    // Focal Instrument Dark Surface
    instrumentSurface: Color(0xFF15201A),
    instrumentWell: Color(0xFF1E2D24),
    instrumentInkPrimary: Color(0xFFF6F4EE),
    instrumentInkMuted: Color(0xFFA9B8AE),
    instrumentBorder: Color(0xFF24362C),
    // Semantic Status Accents
    danger: Color(0xFFB91C1C),
    dangerWash: Color(0xFFFDF2F2),
    dangerBorder: Color(0xFFF5C6C6),
    caution: Color(0xFF9A5B13),
    cautionWash: Color(0xFFFAF1E4),
    cautionBorder: Color(0x409A5B13),
    // Concentric Geometry Radii
    radiusCard: 16.0,
    radiusControl: 10.0,
    radiusButton: 12.0,
    radiusSheet: 20.0,
  );

  /// Dominant warm paper page canvas (`#F6F4EE`).
  final Color canvas;

  /// Elevated clean card surface (`#FFFFFF`).
  final Color surface;

  /// Bottom bar and sticky footer surface (`#FAF9F5`).
  final Color navBar;

  /// Recessed inset wells: inputs, filter pills, timer wells (`#ECE8DF`).
  final Color surfaceRecessed;

  /// Pressed feedback surface (`#E3DED3`).
  final Color surfacePressed;

  /// Primary charcoal ink (`#161614`).
  final Color inkPrimary;

  /// Secondary readable ink (`#57554E`).
  final Color inkSecondary;

  /// Muted metadata and inactive nav ink (`#7D7A71`).
  final Color inkMuted;

  /// 1px warm translucent hairline divider/border (`Color(0x16161614)`).
  final Color hairline;

  /// 1px interactive outline for inputs and secondary actions.
  final Color borderInteractive;

  /// Ultra-soft ambient shadow color (`Color(0x0A161614)`).
  final Color ambientShadowColor;

  /// Primary emerald action fill (`#14532D`).
  final Color accent;

  /// Pressed emerald action fill (`#0F3F22`).
  final Color accentPressed;

  /// Foreground ink on primary emerald buttons (`#FAF9F5`).
  final Color onAccent;

  /// Soft emerald wash for verified/active states (`#E6F2EB`).
  final Color accentWash;

  /// Hairline emerald border for subtle highlighted containers.
  final Color accentBorder;

  /// Focal Instrument Dark card background (`#15201A`).
  final Color instrumentSurface;

  /// Recessed input/control well inside Instrument Dark surfaces (`#1E2D24`).
  final Color instrumentWell;

  /// Primary warm paper ink on Instrument Dark surfaces (`#F6F4EE`).
  final Color instrumentInkPrimary;

  /// Muted sage ink on Instrument Dark surfaces (`#A9B8AE`).
  final Color instrumentInkMuted;

  /// 1px border on Instrument Dark surfaces (`#24362C`).
  final Color instrumentBorder;

  /// Hard Safety Stop / lethal hazard ink and CTA (`#B91C1C`).
  final Color danger;

  /// Hard Safety Stop background wash (`#FDF2F2`).
  final Color dangerWash;

  /// Hard Safety Stop 1px border (`#F5C6C6`).
  final Color dangerBorder;

  /// Caution / voltage / medium difficulty ink (`#9A5B13`).
  final Color caution;

  /// Caution wash (`#FAF1E4`).
  final Color cautionWash;

  /// Caution 1px border.
  final Color cautionBorder;

  /// Outer card corner radius (`16px`).
  final double radiusCard;

  /// Inner control/chip radius (`10px`, 6px concentric inset from card).
  final double radiusControl;

  /// Standalone button radius (`12px`).
  final double radiusButton;

  /// Modal bottom sheet top corner radius (`20px`).
  final double radiusSheet;

  /// Subtle ambient lift used only where elevation clarifies hierarchy.
  List<BoxShadow> get ambientShadow => <BoxShadow>[
        BoxShadow(
          color: ambientShadowColor,
          blurRadius: 10,
          offset: const Offset(0, 2),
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
    Color? onAccent,
    Color? accentWash,
    Color? accentBorder,
    Color? instrumentSurface,
    Color? instrumentWell,
    Color? instrumentInkPrimary,
    Color? instrumentInkMuted,
    Color? instrumentBorder,
    Color? danger,
    Color? dangerWash,
    Color? dangerBorder,
    Color? caution,
    Color? cautionWash,
    Color? cautionBorder,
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
      onAccent: onAccent ?? this.onAccent,
      accentWash: accentWash ?? this.accentWash,
      accentBorder: accentBorder ?? this.accentBorder,
      instrumentSurface: instrumentSurface ?? this.instrumentSurface,
      instrumentWell: instrumentWell ?? this.instrumentWell,
      instrumentInkPrimary: instrumentInkPrimary ?? this.instrumentInkPrimary,
      instrumentInkMuted: instrumentInkMuted ?? this.instrumentInkMuted,
      instrumentBorder: instrumentBorder ?? this.instrumentBorder,
      danger: danger ?? this.danger,
      dangerWash: dangerWash ?? this.dangerWash,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      caution: caution ?? this.caution,
      cautionWash: cautionWash ?? this.cautionWash,
      cautionBorder: cautionBorder ?? this.cautionBorder,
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
      danger: Color.lerp(danger, other.danger, t)!,
      dangerWash: Color.lerp(dangerWash, other.dangerWash, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      caution: Color.lerp(caution, other.caution, t)!,
      cautionWash: Color.lerp(cautionWash, other.cautionWash, t)!,
      cautionBorder: Color.lerp(cautionBorder, other.cautionBorder, t)!,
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
