import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'kinetic_press_shell.dart';

/// Material 3 tonal `StadiumBorder` filter chip (`>= 48dp` touch target):
/// soft recessed neutral at rest snapping cleanly to `accentWash` /
/// `onAccentWash` when selected across both Light and Dark themes.
class FilterPill extends StatelessWidget {
  /// Creates a tonal Material 3 filter chip.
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
    final radius = BorderRadius.circular(999.0);
    final fg = selected ? t.onAccentWash : t.inkPrimary;

    return KineticPressShell(
      onTap: onTap,
      faceColor: selected ? t.accentWash : t.surfaceRecessed,
      pressedFaceColor: selected ? t.accentBorder : t.surfacePressed,
      lipColor: selected ? t.accentBorder : t.hairline,
      border: BorderSide(
        color: selected ? t.accentBorder : Colors.transparent,
        width: selected ? 1.0 : 0.0,
      ),
      borderRadius: radius,
      lipHeight: 1.5,
      splashColor: t.accent.withValues(alpha: 0.12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTapTarget,
          minWidth: AppSpacing.minTapTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 17, color: selected ? t.onAccentWash : t.inkSecondary),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyCompactBold.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (trailingCount != null) ...<Widget>[
                const SizedBox(width: 6),
                Text(
                  '$trailingCount',
                  style: text.monoCaptionBold.copyWith(
                    color: selected
                        ? t.onAccentWash.withValues(alpha: 0.8)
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
