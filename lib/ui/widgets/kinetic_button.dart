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

/// Natural tactile button with soft `14px` corners, subtle `2.5px` tonal
/// bottom depth (never harsh black outlines), and crisp `0.97` spring press
/// driven by [KineticPressShell].
class KineticButton extends StatelessWidget {
  /// Creates a tactile button.
  const KineticButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = KineticButtonVariant.primary,
    this.fullWidth = true,
    this.compact = false,
    this.height,
    this.iconOffset = Offset.zero,
  });

  /// Button caption text (ellipsized safely for `1.15x` Ahem test scaling).
  final String label;

  /// Tap callback. When null, renders disabled with muted surface.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? icon;

  /// Surface/lip color polarity.
  final KineticButtonVariant variant;

  /// Expands horizontally to fill parent width when true.
  final bool fullWidth;

  /// Uses slightly tighter horizontal padding inside compact control rows.
  final bool compact;

  /// Optional explicit minimum height (for example `46px` equal-height pairs).
  final double? height;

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
      border = BorderSide(color: t.hairline, width: 1.0);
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
          faceColor = t.instrumentSurface;
          pressedColor = t.instrumentWell;
          lipColor = t.carbonEdge;
          foreground = t.instrumentInkPrimary;
          border = BorderSide.none;
          break;
        case KineticButtonVariant.danger:
          faceColor = t.danger;
          pressedColor = const Color(0xFFA62424);
          lipColor = const Color(0xFF8E1E1E);
          foreground = t.onAccent;
          border = BorderSide.none;
          break;
        case KineticButtonVariant.surface:
          faceColor = t.surface;
          pressedColor = t.surfaceRecessed;
          lipColor = const Color(0xFFD3DCE8);
          foreground = t.inkPrimary;
          border = BorderSide(color: t.hairline, width: 1.0);
          break;
      }
    }

    final resolvedHeight = height ?? (compact ? 44.0 : AppSpacing.buttonHeight);

    final content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: resolvedHeight,
        minWidth: AppSpacing.minTapTarget,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.md : AppSpacing.lg,
          vertical: compact ? 8 : AppSpacing.md,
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
      lipHeight: 2.5,
      hapticDanger: variant == KineticButtonVariant.danger,
      splashColor: foreground.withValues(alpha: 0.14),
      highlightColor: foreground.withValues(alpha: 0.06),
      fullWidth: fullWidth,
      child: content,
    );
  }
}
