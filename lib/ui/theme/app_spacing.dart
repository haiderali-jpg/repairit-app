/// Strict 8px grid spacing tokens from `DESIGN.md`.
abstract final class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  /// Minimum interactive tap target dimension.
  static const double minTapTarget = 44.0;

  /// Standard primary and secondary button height.
  static const double buttonHeight = 48.0;
}

/// Strict 2-radius scale from `DESIGN.md` (never pill/stadium shapes).
abstract final class AppRadii {
  /// Flat containers, category tiles, buttons, bottom sheets, alert cards.
  static const double container = 12.0;

  /// Text fields, filter chips, badges, thumbnail boxes.
  static const double control = 6.0;
}
