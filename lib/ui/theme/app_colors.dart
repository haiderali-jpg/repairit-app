import 'package:flutter/material.dart';

import 'repairit_tokens.dart';

/// Convenience static light aliases backed by [RepairItTokens.light].
///
/// Widgets should prefer `context.tokens` so Dark Mode updates automatically.
abstract final class AppColors {
  static const Color canvas = Color(0xFFF6F7F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceContainer = Color(0xFFEFF2F6);
  static const Color navBar = Color(0xFFF0F3F8);
  static const Color surfaceRecessed = Color(0xFFE6EBF2);
  static const Color surfacePressed = Color(0xFFDCE3EE);

  static const Color divider = Color(0xFFE2E8F0);
  static const Color borderInteractive = Color(0xFFB4C0D0);

  static const Color inkPrimary = Color(0xFF1B222C);
  static const Color inkSecondary = Color(0xFF4A5668);
  static const Color inkMuted = Color(0xFF657285);

  static const Color accent = Color(0xFF2563A8);
  static const Color accentPressed = Color(0xFF1D4F88);
  static const Color accentEdge = Color(0xFF173F6E);
  static const Color carbonEdge = Color(0xFF12161C);
  static const Color accentInk = Color(0xFFFFFFFF);
  static const Color accentWash = Color(0xFFE4EFFC);
  static const Color onAccentWash = Color(0xFF163B66);
  static const Color accentBorder = Color(0xFFC4DBFA);

  static const Color positive = Color(0xFF1A6E4E);
  static const Color positiveTint = Color(0xFFE6F5EE);

  static const Color instrumentSurface = Color(0xFF1E242C);
  static const Color instrumentWell = Color(0xFF28303B);
  static const Color instrumentInkPrimary = Color(0xFFF4F7FA);
  static const Color instrumentInkMuted = Color(0xFFA3B1C2);
  static const Color instrumentBorder = Color(0xFF384352);
  static const Color dockInactive = Color(0xFF4A5668);

  static const Color caution = Color(0xFF8E570A);
  static const Color cautionTint = Color(0xFFFEF4E2);

  static const Color negative = Color(0xFFC53030);
  static const Color negativeTint = Color(0xFFFDECEC);
  static const Color negativeBorder = Color(0xFFF4B8B8);

  /// Reference to canonical [RepairItTokens.light].
  static const RepairItTokens tokens = RepairItTokens.light;
}
