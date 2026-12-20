import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'kinetic_press_shell.dart';

/// Physical `3px`-lipped filter pill (`>= 44px` height, `10px` radius): crisp
/// `#FFFFFF` resting surface snapping to bold Deep Ink (`#111318`) with a
/// Cobalt Blue (`#0175C2`) indicator dot when selected.
class FilterPill extends StatelessWidget {
  /// Creates a physical press-down filter pill.
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.trailingCount,
  });

  /// Pill label text.
  final String label;

  /// Whether this filter is currently active.
  final bool selected;

  /// Tap callback.
  final VoidCallback onTap;

  /// Optional leading icon.
  final IconData? icon;

  /// Optional compact tabular count shown alongside the label.
  final int? trailingCount;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final radius = BorderRadius.circular(t.radiusControl);

    return KineticPressShell(
      onTap: onTap,
      faceColor: selected ? t.inkPrimary : t.surface,
      pressedFaceColor: selected ? t.instrumentWell : t.surfaceRecessed,
      lipColor: selected ? t.carbonEdge : const Color(0xFFC5CCD6),
      border: BorderSide(
        color: selected ? t.inkPrimary : t.hairline,
        width: 1.5,
      ),
      borderRadius: radius,
      lipHeight: 3.0,
      splashColor: selected
          ? t.accent.withValues(alpha: 0.22)
          : t.accent.withValues(alpha: 0.10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (selected && icon == null) ...<Widget>[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: t.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ] else if (icon != null) ...<Widget>[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? t.accent : t.inkSecondary,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: selected
                      ? text.bodyCompactBold
                          .copyWith(color: t.instrumentInkPrimary)
                      : text.bodyCompactBold.copyWith(
                          color: t.inkPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                ),
              ),
              if (trailingCount != null) ...<Widget>[
                const SizedBox(width: 6),
                Text(
                  '$trailingCount',
                  style: text.monoCaptionBold.copyWith(
                    color: selected ? t.accent : t.inkMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
