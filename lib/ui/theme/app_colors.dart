import 'package:flutter/material.dart';

/// Exact color tokens from `DESIGN.md`. Light mode only — no dark mode.
abstract final class AppColors {
  /// App scaffold background.
  static const Color canvas = Color(0xFFF6F4EF);

  /// Flat surface for cards, bottom bar, bottom sheets, and input fills.
  static const Color surface = Color(0xFFFFFFFF);

  /// 1px container border and internal hairline row divider.
  static const Color divider = Color(0xFFE5E2DC);

  /// 1px border for text inputs, unselected chips, and secondary buttons.
  static const Color borderInteractive = Color(0xFFCFCBC2);

  /// Primary headings, body text, icons, and mono values.
  static const Color inkPrimary = Color(0xFF141413);

  /// Secondary descriptions, labels, and metadata.
  static const Color inkSecondary = Color(0xFF5C5A54);

  /// Hints, timestamps, inactive nav icons, and empty-state icons.
  static const Color inkMuted = Color(0xFF6E6B63);

  /// Single brand accent (primary CTA, active tab, active selector state).
  static const Color accent = Color(0xFF14532D);

  /// Foreground ink displayed on [accent] surfaces.
  static const Color accentInk = Color(0xFFFFFFFF);

  /// Positive semantic status (`Safe`, `Fixed DIY`, verified key).
  static const Color positive = Color(0xFF15803D);

  /// Subtle tint surface for positive badges and banners.
  static const Color positiveTint = Color(0xFFEDF7F0);

  /// Caution semantic status (`Caution`, unverified AI suggestion, offline).
  static const Color caution = Color(0xFFB45309);

  /// Subtle tint surface for caution badges and unverified AI fallback boxes.
  static const Color cautionTint = Color(0xFFFDF4E7);

  /// Danger semantic status (`Danger`, Hard Safety Stop, API errors).
  static const Color negative = Color(0xFFB91C1C);

  /// Subtle tint surface for Hard Safety Stop gate and error banners.
  static const Color negativeTint = Color(0xFFFCEEEE);
}
