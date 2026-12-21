import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'kinetic_press_shell.dart';

/// Soft tactile filter pill (`>= 44px` height, `10px` radius): calm `#FAFBFD`
/// resting surface with a whisper-light `1px` border, snapping to Workshop
/// Cobalt (`#2B6CB0`) when selected.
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
      faceColor: selected ? t.accent : t.surface,
      pressedFaceColor: selected ? t.accentPressed : t.surfaceRecessed,
      lipColor: selected ? t.accentEdge : const Color(0xFFD3DCE8),
      border: BorderSide(
        color: selected ? t.accent : t.hairline,
        width: 1.0,
      ),
      borderRadius: radius,
      lipHeight: 2.0,
      splashColor: selected
          ? t.onAccent.withValues(alpha: 0.16)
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
                    color: selected
                        ? t.onAccent.withValues(alpha: 0.85)
                        : t.inkMuted,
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
