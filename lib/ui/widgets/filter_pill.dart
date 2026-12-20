import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'tactile_pressable.dart';

/// High-contrast `10px`-radius, `>= 44px`-height filter pill: crisp `#FFFFFF`
/// resting surface with `1.5px` border, snapping to bold Carbon Black
/// (`#111114`) with an Electric Orange indicator dot when selected.
class FilterPill extends StatelessWidget {
  /// Creates a crisp filter pill.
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

  /// Tap callback (selection haptic fires automatically).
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
    final duration = AppTheme.motionDuration(
      context,
      const Duration(milliseconds: 140),
    );

    return TactilePressable(
      onTap: onTap,
      borderRadius: radius,
      haptic: TactileHaptic.selection,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? t.inkPrimary : t.surface,
          borderRadius: radius,
          border: Border.all(
            color: selected ? t.inkPrimary : t.hairline,
            width: 1.5,
          ),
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
    );
  }
}
