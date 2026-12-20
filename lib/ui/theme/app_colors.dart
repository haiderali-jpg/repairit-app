import 'package:flutter/material.dart';

import 'repairit_tokens.dart';

/// Convenience static aliases backed by [RepairItTokens.light] so every
/// palette value originates from a single source of truth.
abstract final class AppColors {
  static const Color canvas = Color(0xFFF4F5F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color navBar = Color(0xFF111318);
  static const Color surfaceRecessed = Color(0xFFE5E7EB);
  static const Color surfacePressed = Color(0xFFD1D5DB);

  static const Color divider = Color(0xFFE2E6EC);
  static const Color borderInteractive = Color(0xFF111318);

  static const Color inkPrimary = Color(0xFF111318);
  static const Color inkSecondary = Color(0xFF3F4550);
  static const Color inkMuted = Color(0xFF6B7280);

  static const Color accent = Color(0xFF0175C2);
  static const Color accentPressed = Color(0xFF0166AB);
  static const Color accentEdge = Color(0xFF015CA0);
  static const Color carbonEdge = Color(0xFF05070A);
  static const Color accentInk = Color(0xFFFFFFFF);
  static const Color accentWash = Color(0xFFE8F4FC);

  static const Color positive = Color(0xFF15803D);
  static const Color positiveTint = Color(0xFFECFDF3);

  static const Color instrumentSurface = Color(0xFF111318);
  static const Color instrumentWell = Color(0xFF1B1F27);
  static const Color instrumentInkPrimary = Color(0xFFFFFFFF);
  static const Color instrumentInkMuted = Color(0xFF9CA3AF);
  static const Color instrumentBorder = Color(0xFF2B313D);
  static const Color dockInactive = Color(0xFF8B93A1);

  static const Color caution = Color(0xFFB45309);
  static const Color cautionTint = Color(0xFFFEF3C7);

  static const Color negative = Color(0xFFDC2626);
  static const Color negativeTint = Color(0xFFFEF2F2);
  static const Color negativeBorder = Color(0xFFDC2626);

  /// Reference to canonical [RepairItTokens.light].
  static const RepairItTokens tokens = RepairItTokens.light;
}
