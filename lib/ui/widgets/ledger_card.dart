import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/repairit_tokens.dart';
import 'grain_overlay.dart';

/// Crisp structural container with `1.5px` borders (`#E5E7EB` resting,
/// `#111114` when [selected]), optional hard-edged offset shadow, and Carbon
/// Black polarity for focal instrument blocks.
///
/// Wraps content in `Material(type: MaterialType.transparency)` so child
/// `InkWell` / `SwitchListTile` widgets never throw ink-splash assertions.
class LedgerCard extends StatelessWidget {
  /// Creates a crisp structured container card.
  const LedgerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
    this.borderColor,
    this.borderWidth = 1.5,
    this.borderRadius,
    this.elevated = false,
    this.selected = false,
    this.recessed = false,
    this.darkInstrument = false,
    this.grain = false,
  });

  /// Content displayed inside the card.
  final Widget child;

  /// Internal padding (defaults to `16px`).
  final EdgeInsetsGeometry padding;

  /// Optional explicit surface background override.
  final Color? color;

  /// Optional explicit border color override.
  final Color? borderColor;

  /// Border stroke thickness (defaults to crisp `1.5px`).
  final double borderWidth;

  /// Optional explicit corner radius (defaults to `16px`).
  final double? borderRadius;

  /// Adds hard-edged tactile offset shadow (`0, 3`, `blurRadius: 0`).
  final bool elevated;

  /// Switches resting border to sharp Carbon Black (`#111114`).
  final bool selected;

  /// Uses recessed cool gray fill (`#E5E7EB`).
  final bool recessed;

  /// Uses bold Carbon Black surface (`#111114`) with dark border.
  final bool darkInstrument;

  /// Overlays subtle deterministic noise for tactile hardware depth.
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
                : t.surface);

    final resolvedBorder = borderColor ??
        (darkInstrument
            ? t.instrumentBorder
            : selected
                ? t.borderInteractive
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
        border: Border.all(color: resolvedBorder, width: borderWidth),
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
