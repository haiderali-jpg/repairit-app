import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'tactile_pressable.dart';

/// Tactile `10px`-radius, `>= 44px`-height filter pill with recessed stone
/// inactive state (`#ECE8DF`) and deep emerald active state (`#14532D`).
class FilterPill extends StatelessWidget {
  /// Creates a tactile filter pill.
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

  /// Optional leading 1.5px Lucide icon.
  final IconData? icon;

  /// Optional compact tabular count shown alongside the label.
  final int? trailingCount;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final radius = BorderRadius.circular(t.radiusControl);
    final duration = AppTheme.motionDuration(context, const Duration(milliseconds: 140));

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
          color: selected ? t.accent : t.surfaceRecessed,
          borderRadius: radius,
          border: Border.all(
            color: selected ? t.accent : t.hairline,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(
                icon,
                size: 16,
                color: selected ? t.onAccent : t.inkSecondary,
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: selected
                    ? text.bodyCompactBold.copyWith(color: t.onAccent)
                    : text.bodyCompact.copyWith(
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
                  color: selected
                      ? t.onAccent.withValues(alpha: 0.78)
                      : t.inkMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
