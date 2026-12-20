import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'kinetic_press_shell.dart';

/// Visual polarity for [KineticButton].
enum KineticButtonVariant {
  primary,
  carbon,
  danger,
  surface,
}

/// Hardware-tactile button with a solid `4px` 3D bottom lip driven by
/// [KineticPressShell]'s finite [AnimationController] (`85ms` down / `160ms`
/// spring-back), guaranteeing a visible physical depression even on quick taps.
class KineticButton extends StatelessWidget {
  /// Creates a mechanical hardware button.
  const KineticButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = KineticButtonVariant.primary,
    this.fullWidth = true,
    this.compact = false,
    this.iconOffset = Offset.zero,
  });

  /// Button caption text (ellipsized safely for `1.15x` Ahem test scaling).
  final String label;

  /// Tap callback. When null, renders disabled with flat bevel.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? icon;

  /// Surface/lip color polarity.
  final KineticButtonVariant variant;

  /// Expands horizontally to fill parent width when true.
  final bool fullWidth;

  /// Uses slightly tighter horizontal padding inside compact control rows.
  final bool compact;

  /// Optional optical nudge for asymmetric icons (e.g., Play `+1.5px` right).
  final Offset iconOffset;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(t.radiusButton);

    final Color faceColor;
    final Color pressedColor;
    final Color lipColor;
    final Color foreground;
    final BorderSide border;

    if (!enabled) {
      faceColor = t.surfaceRecessed;
      pressedColor = t.surfaceRecessed;
      lipColor = t.surfacePressed;
      foreground = t.inkMuted;
      border = BorderSide(color: t.hairline, width: 1.5);
    } else {
      switch (variant) {
        case KineticButtonVariant.primary:
          faceColor = t.accent;
          pressedColor = t.accentPressed;
          lipColor = t.accentEdge;
          foreground = t.onAccent;
          border = BorderSide.none;
          break;
        case KineticButtonVariant.carbon:
          faceColor = t.inkPrimary;
          pressedColor = t.instrumentWell;
          lipColor = t.carbonEdge;
          foreground = t.instrumentInkPrimary;
          border = BorderSide(color: t.instrumentBorder, width: 1);
          break;
        case KineticButtonVariant.danger:
          faceColor = t.danger;
          pressedColor = const Color(0xFFB91C1C);
          lipColor = const Color(0xFF991B1B);
          foreground = t.onAccent;
          border = BorderSide.none;
          break;
        case KineticButtonVariant.surface:
          faceColor = t.surface;
          pressedColor = t.surfaceRecessed;
          lipColor = const Color(0xFFC5CCD6);
          foreground = t.inkPrimary;
          border = BorderSide(color: t.borderInteractive, width: 1.5);
          break;
      }
    }

    final minHeight = widgetMinHeight(compact);

    final content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: minHeight,
        minWidth: AppSpacing.minTapTarget,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.md : AppSpacing.lg,
          vertical: compact ? 10 : AppSpacing.md,
        ),
        child: Row(
          mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Transform.translate(
                offset: iconOffset,
                child: Icon(
                  icon,
                  size: compact ? 17 : 19,
                  color: foreground,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.cardTitle.copyWith(
                  fontSize: compact ? 14 : 15.5,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return KineticPressShell(
      onTap: onPressed,
      faceColor: faceColor,
      pressedFaceColor: pressedColor,
      lipColor: lipColor,
      border: border,
      borderRadius: radius,
      lipHeight: 4.0,
      hapticDanger: variant == KineticButtonVariant.danger,
      splashColor: foreground.withValues(alpha: 0.14),
      highlightColor: foreground.withValues(alpha: 0.06),
      fullWidth: fullWidth,
      child: content,
    );
  }

  double widgetMinHeight(bool isCompact) =>
      isCompact ? 44.0 : AppSpacing.buttonHeight;
}
