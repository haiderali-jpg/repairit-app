import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/repairit_tokens.dart';
import 'grain_overlay.dart';

/// Soft Material 3 tonal surface container (`22dp` radius by default).
///
/// Uses tonal surface elevation instead of wireframe borders; only paints a
/// subtle outline when [borderColor] is passed or [selected] is true.
/// Wraps content in `Material(type: MaterialType.transparency)` so child
/// `InkWell` / `SwitchListTile` widgets never throw ink-splash assertions.
class LedgerCard extends StatelessWidget {
  /// Creates a tonal Material 3 surface card.
  const LedgerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
    this.borderColor,
    this.borderWidth = 0.0,
    this.borderRadius,
    this.elevated = false,
    this.selected = false,
    this.tonal = false,
    this.recessed = false,
    this.darkInstrument = false,
    this.grain = false,
  });

  /// Content displayed inside the card.
  final Widget child;

  /// Internal padding (defaults to `16dp`).
  final EdgeInsetsGeometry padding;

  /// Optional explicit surface background override.
  final Color? color;

  /// Optional explicit border color override.
  final Color? borderColor;

  /// Border stroke thickness (defaults to `0.0` for clean tonal elevation).
  final double borderWidth;

  /// Optional explicit corner radius (defaults to `22dp`).
  final double? borderRadius;

  /// Adds restrained soft diffuse Material 3 elevation shadow.
  final bool elevated;

  /// Paints a soft `1dp` accent outline when true.
  final bool selected;

  /// Uses `surfaceContainer` tonal fill.
  final bool tonal;

  /// Uses `surfaceRecessed` tonal fill.
  final bool recessed;

  /// Uses soft charcoal `instrumentSurface` fill.
  final bool darkInstrument;

  /// Overlays subtle deterministic noise for tactile depth.
  final bool grain;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radiusValue = borderRadius ?? t.radiusCard;
    final radius = BorderRadius.circular(radiusValue);

    final resolvedColor = color ??
        (darkInstrument
            ? t.instrumentSurface
            : recessed
                ? t.surfaceRecessed
                : tonal
                    ? t.surfaceContainer
                    : t.surface);

    final effectiveBorderWidth = borderWidth > 0.0
        ? borderWidth
        : (borderColor != null || selected)
            ? 1.0
            : 0.0;

    final resolvedBorder = borderColor ??
        (darkInstrument
            ? t.instrumentBorder
            : selected
                ? t.accentBorder
                : t.hairline);

    final innerContent = Material(
      type: MaterialType.transparency,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: child,
      ),
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: resolvedColor,
        borderRadius: radius,
        border: effectiveBorderWidth > 0.0
            ? Border.all(color: resolvedBorder, width: effectiveBorderWidth)
            : null,
        boxShadow: elevated ? t.ambientShadow : null,
      ),
      child: grain
          ? Stack(
              children: <Widget>[
                innerContent,
                Positioned.fill(
                  child: darkInstrument
                      ? GrainOverlay.onDark(borderRadius: radius)
                      : GrainOverlay(borderRadius: radius),
                ),
              ],
            )
          : innerContent,
    );
  }
}
