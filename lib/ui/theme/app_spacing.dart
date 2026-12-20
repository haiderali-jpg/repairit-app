/// Strict 4px/8px Gestalt spacing scale.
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

/// Concentric corner-radius hierarchy.
///
/// Outer cards (`16px`) hold inner controls/chips (`10px`) for a `6px`
/// concentric inset delta. Standalone buttons use `12px`; modal sheets `20px`.
abstract final class AppRadii {
  /// Outer elevated/grouped containers (`16px`).
  static const double container = 16.0;

  /// Standalone primary and secondary buttons (`12px`).
  static const double button = 12.0;

  /// Inner controls, filter pills, recessed timer wells, badges (`10px`).
  static const double control = 10.0;

  /// Modal bottom sheet top corners (`20px`).
  static const double sheet = 20.0;
}
