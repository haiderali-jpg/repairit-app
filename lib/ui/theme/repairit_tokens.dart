import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Single source of truth for RepairIt's locked Material 3 tonal palettes
/// (Light and Dark), harmonized with the Cobalt/Sky launcher icon.
///
/// Uses tonal surface elevation instead of wireframe borders, zero Android
/// Dynamic Color, and zero harsh pure `#000000` dark surfaces.
@immutable
class RepairItTokens extends ThemeExtension<RepairItTokens> {
  /// Creates an immutable token bundle.
  const RepairItTokens({
    required this.canvas,
    required this.surface,
    required this.surfaceContainer,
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
    required this.onAccentWash,
    required this.accentBorder,
    required this.instrumentSurface,
    required this.instrumentWell,
    required this.instrumentInkPrimary,
    required this.instrumentInkMuted,
    required this.instrumentBorder,
    required this.dockInactive,
    required this.danger,
    required this.dangerCta,
    required this.dangerWash,
    required this.onDangerWash,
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

  /// Calm daylight Material 3 Light palette.
  static const RepairItTokens light = RepairItTokens(
    canvas: Color(0xFFF6F7F9),
    surface: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFEFF2F6),
    navBar: Color(0xFFF0F3F8),
    surfaceRecessed: Color(0xFFE6EBF2),
    surfacePressed: Color(0xFFDCE3EE),
    inkPrimary: Color(0xFF1B222C),
    inkSecondary: Color(0xFF4A5668),
    inkMuted: Color(0xFF657285),
    hairline: Color(0xFFE2E8F0),
    borderInteractive: Color(0xFFB4C0D0),
    ambientShadowColor: Color(0x0A1B222C),
    accent: Color(0xFF2563A8),
    accentPressed: Color(0xFF1D4F88),
    accentEdge: Color(0xFF173F6E),
    carbonEdge: Color(0xFF12161C),
    onAccent: Color(0xFFFFFFFF),
    accentWash: Color(0xFFE4EFFC),
    onAccentWash: Color(0xFF163B66),
    accentBorder: Color(0xFFC4DBFA),
    instrumentSurface: Color(0xFF1E242C),
    instrumentWell: Color(0xFF28303B),
    instrumentInkPrimary: Color(0xFFF4F7FA),
    instrumentInkMuted: Color(0xFFA3B1C2),
    instrumentBorder: Color(0xFF384352),
    dockInactive: Color(0xFF4A5668),
    danger: Color(0xFFC53030),
    dangerCta: Color(0xFFC53030),
    dangerWash: Color(0xFFFDECEC),
    onDangerWash: Color(0xFF8C1D1D),
    dangerBorder: Color(0xFFF4B8B8),
    caution: Color(0xFF8E570A),
    cautionWash: Color(0xFFFEF4E2),
    cautionBorder: Color(0xFFF2D299),
    safe: Color(0xFF1A6E4E),
    safeWash: Color(0xFFE6F5EE),
    safeBorder: Color(0xFFB2E0CB),
    radiusCard: 22.0,
    radiusControl: 14.0,
    radiusButton: 999.0,
    radiusSheet: 28.0,
  );

  /// Soft deep charcoal/slate Material 3 Dark palette (`#121417`–`#1E2228`).
  static const RepairItTokens dark = RepairItTokens(
    canvas: Color(0xFF121417),
    surface: Color(0xFF1B1F25),
    surfaceContainer: Color(0xFF171A1F),
    navBar: Color(0xFF181C22),
    surfaceRecessed: Color(0xFF232932),
    surfacePressed: Color(0xFF2C3340),
    inkPrimary: Color(0xFFEDF1F7),
    inkSecondary: Color(0xFFB4BFCE),
    inkMuted: Color(0xFF8E9BAD),
    hairline: Color(0xFF2B3340),
    borderInteractive: Color(0xFF434E5F),
    ambientShadowColor: Color(0x28000000),
    accent: Color(0xFF7AB3F0),
    accentPressed: Color(0xFF63A2E6),
    accentEdge: Color(0xFF4B89CE),
    carbonEdge: Color(0xFF0D1014),
    onAccent: Color(0xFF0D2540),
    accentWash: Color(0xFF1E334D),
    onAccentWash: Color(0xFFD5E6FA),
    accentBorder: Color(0xFF2D4C73),
    instrumentSurface: Color(0xFF181D24),
    instrumentWell: Color(0xFF222933),
    instrumentInkPrimary: Color(0xFFF0F4F8),
    instrumentInkMuted: Color(0xFF98A6B8),
    instrumentBorder: Color(0xFF303A48),
    dockInactive: Color(0xFF98A6B8),
    danger: Color(0xFFF27B7B),
    dangerCta: Color(0xFFC53030),
    dangerWash: Color(0xFF2D191B),
    onDangerWash: Color(0xFFFBD5D5),
    dangerBorder: Color(0xFF6B2B2E),
    caution: Color(0xFFF2C16B),
    cautionWash: Color(0xFF2B2214),
    cautionBorder: Color(0xFF5C4620),
    safe: Color(0xFF68CFA2),
    safeWash: Color(0xFF152922),
    safeBorder: Color(0xFF265242),
    radiusCard: 22.0,
    radiusControl: 14.0,
    radiusButton: 999.0,
    radiusSheet: 28.0,
  );

  /// Scaffold canvas (`surface`).
  final Color canvas;

  /// Elevated card surface (`surfaceContainerLowest` / `surfaceContainerLow`).
  final Color surface;

  /// Subtle tonal container fill (`surfaceContainer`).
  final Color surfaceContainer;

  /// Material 3 bottom `NavigationBar` surface.
  final Color navBar;

  /// Recessed tonal surface for inactive chips/pills/wells (`surfaceContainerHigh`).
  final Color surfaceRecessed;

  /// Pressed tonal surface (`surfaceContainerHighest`).
  final Color surfacePressed;

  /// Primary text ink (`onSurface`).
  final Color inkPrimary;

  /// Secondary text ink (`onSurfaceVariant`).
  final Color inkSecondary;

  /// Muted metadata text ink.
  final Color inkMuted;

  /// Subtle tonal divider color.
  final Color hairline;

  /// Interactive outline color where borders are required.
  final Color borderInteractive;

  /// Restrained soft diffuse elevation shadow color.
  final Color ambientShadowColor;

  /// Brand Cobalt accent (`primary`).
  final Color accent;

  /// Pressed accent state.
  final Color accentPressed;

  /// Subtle `2dp` tonal bottom depth for primary buttons.
  final Color accentEdge;

  /// Subtle `2dp` tonal bottom depth for dark slate buttons.
  final Color carbonEdge;

  /// Foreground ink on solid [accent] fills (`onPrimary`).
  final Color onAccent;

  /// Soft tonal accent container (`primaryContainer`).
  final Color accentWash;

  /// High-contrast foreground ink on [accentWash] (`onPrimaryContainer`).
  final Color onAccentWash;

  /// Soft accent container border.
  final Color accentBorder;

  /// Soft charcoal surface for timer well / camera shell / savings hero.
  final Color instrumentSurface;

  /// Inner recessed surface on [instrumentSurface].
  final Color instrumentWell;

  /// Primary foreground ink on [instrumentSurface].
  final Color instrumentInkPrimary;

  /// Muted foreground ink on [instrumentSurface].
  final Color instrumentInkMuted;

  /// Subtle border on [instrumentSurface].
  final Color instrumentBorder;

  /// Inactive icon/label color on bottom `NavigationBar`.
  final Color dockInactive;

  /// Error / hazard accent ink (`error`).
  final Color danger;

  /// Solid crimson CTA fill kept crisp in both Light and Dark modes.
  final Color dangerCta;

  /// Soft tonal error/warning container (`errorContainer`).
  final Color dangerWash;

  /// High-contrast text/icon ink on [dangerWash] (`onErrorContainer`).
  final Color onDangerWash;

  /// Soft error container border.
  final Color dangerBorder;

  /// Warm amber caution ink.
  final Color caution;

  /// Soft caution container tint.
  final Color cautionWash;

  /// Soft caution container border.
  final Color cautionBorder;

  /// Calm sage green safe ink.
  final Color safe;

  /// Soft safe container tint.
  final Color safeWash;

  /// Soft safe container border.
  final Color safeBorder;

  /// Outer card corner radius (`22dp`).
  final double radiusCard;

  /// Inner control/thumbnail/banner corner radius (`14dp`).
  final double radiusControl;

  /// `StadiumBorder` pill button corner radius (`999dp`).
  final double radiusButton;

  /// Modal bottom sheet top corner radius (`28dp`).
  final double radiusSheet;

  /// Restrained soft Material 3 elevation shadow.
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
    Color? surfaceContainer,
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
    Color? onAccentWash,
    Color? accentBorder,
    Color? instrumentSurface,
    Color? instrumentWell,
    Color? instrumentInkPrimary,
    Color? instrumentInkMuted,
    Color? instrumentBorder,
    Color? dockInactive,
    Color? danger,
    Color? dangerCta,
    Color? dangerWash,
    Color? onDangerWash,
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
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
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
      onAccentWash: onAccentWash ?? this.onAccentWash,
      accentBorder: accentBorder ?? this.accentBorder,
      instrumentSurface: instrumentSurface ?? this.instrumentSurface,
      instrumentWell: instrumentWell ?? this.instrumentWell,
      instrumentInkPrimary: instrumentInkPrimary ?? this.instrumentInkPrimary,
      instrumentInkMuted: instrumentInkMuted ?? this.instrumentInkMuted,
      instrumentBorder: instrumentBorder ?? this.instrumentBorder,
      dockInactive: dockInactive ?? this.dockInactive,
      danger: danger ?? this.danger,
      dangerCta: dangerCta ?? this.dangerCta,
      dangerWash: dangerWash ?? this.dangerWash,
      onDangerWash: onDangerWash ?? this.onDangerWash,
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
      surfaceContainer:
          Color.lerp(surfaceContainer, other.surfaceContainer, t)!,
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
      onAccentWash: Color.lerp(onAccentWash, other.onAccentWash, t)!,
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
      dangerCta: Color.lerp(dangerCta, other.dangerCta, t)!,
      dangerWash: Color.lerp(dangerWash, other.dangerWash, t)!,
      onDangerWash: Color.lerp(onDangerWash, other.onDangerWash, t)!,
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
