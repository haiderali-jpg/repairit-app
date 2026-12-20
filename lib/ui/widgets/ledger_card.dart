import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/repairit_tokens.dart';
import 'grain_overlay.dart';

/// Tactile warm-paper or anodized-instrument container with `16px` outer
/// radius, `1px` hairline border, optional ambient lift, and an integrated
/// `Material(type: transparency)` wrapper so child `InkWell` / `ListTile`
/// widgets never throw ink-splash assertions.
class LedgerCard extends StatelessWidget {
  /// Creates a structured container card.
  const LedgerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
    this.borderColor,
    this.borderRadius,
    this.elevated = false,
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

  /// Optional explicit 1px border color override.
  final Color? borderColor;

  /// Optional explicit corner radius (defaults to `16px`).
  final double? borderRadius;

  /// Adds ultra-soft ambient elevation where hierarchy benefits.
  final bool elevated;

  /// Uses the recessed stone well fill (`#ECE8DF`).
  final bool recessed;

  /// Uses the focal Instrument Dark surface (`#15201A`) with subtle grain.
  final bool darkInstrument;

  /// Overlays subtle deterministic ~2% paper/anodized noise.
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
        (darkInstrument ? t.instrumentBorder : t.hairline);

    final showGrain = grain || darkInstrument;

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
        border: Border.all(color: resolvedBorder, width: 1),
        boxShadow: elevated ? t.ambientShadow : null,
      ),
      child: showGrain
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
