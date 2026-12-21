import 'package:flutter/material.dart';

import 'repairit_tokens.dart';

/// Convenience static aliases backed by [RepairItTokens.light] so every
/// palette value originates from a single source of truth.
abstract final class AppColors {
  static const Color canvas = Color(0xFFF3F5F8);
  static const Color surface = Color(0xFFFAFBFD);
  static const Color navBar = Color(0xFF1F2937);
  static const Color surfaceRecessed = Color(0xFFEAEFF5);
  static const Color surfacePressed = Color(0xFFDFE6F0);

  static const Color divider = Color(0xFFDCE3EC);
  static const Color borderInteractive = Color(0xFFB8C6D8);

  static const Color inkPrimary = Color(0xFF1E2631);
  static const Color inkSecondary = Color(0xFF556274);
  static const Color inkMuted = Color(0xFF8693A5);

  static const Color accent = Color(0xFF2B6CB0);
  static const Color accentPressed = Color(0xFF22558C);
  static const Color accentEdge = Color(0xFF1D4B7A);
  static const Color carbonEdge = Color(0xFF141B24);
  static const Color accentInk = Color(0xFFFFFFFF);
  static const Color accentWash = Color(0xFFEBF3FC);
  static const Color accentBorder = Color(0xFFC7DCF7);

  static const Color positive = Color(0xFF1E7A56);
  static const Color positiveTint = Color(0xFFE7F6EF);

  static const Color instrumentSurface = Color(0xFF1F2937);
  static const Color instrumentWell = Color(0xFF283546);
  static const Color instrumentInkPrimary = Color(0xFFF8FAFC);
  static const Color instrumentInkMuted = Color(0xFF94A3B8);
  static const Color instrumentBorder = Color(0xFF334155);
  static const Color dockInactive = Color(0xFF94A3B8);

  static const Color caution = Color(0xFF9A6310);
  static const Color cautionTint = Color(0xFFFEF5E4);

  static const Color negative = Color(0xFFC53030);
  static const Color negativeTint = Color(0xFFFDECEC);
  static const Color negativeBorder = Color(0xFFF5B8B8);

  /// Reference to canonical [RepairItTokens.light].
  static const RepairItTokens tokens = RepairItTokens.light;
}
