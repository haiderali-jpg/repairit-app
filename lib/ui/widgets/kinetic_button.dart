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

/// Material 3 `StadiumBorder` pill button (`>= 48dp` target) with subtle
/// `2dp` tonal depth and tactile `0.97` spring press via [KineticPressShell].
class KineticButton extends StatelessWidget {
  /// Creates a tactile pill button.
  const KineticButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.variant = KineticButtonVariant.primary,
    this.fullWidth = true,
    this.compact = false,
    this.height,
    this.iconOffset = Offset.zero,
  });

  /// Button caption text (ellipsized safely for `1.15x`–`1.3x` text scaling).
  final String label;

  /// Tap callback. When null, renders disabled with muted tonal surface.
  final VoidCallback? onPressed;

  /// Optional leading icon.
  final IconData? icon;

  /// Optional custom leading widget (e.g., [BlurCrossfadeIcon]). Overrides [icon].
  final Widget? leading;

  /// Surface/lip color polarity.
  final KineticButtonVariant variant;

  /// Expands horizontally to fill parent width when true.
  final bool fullWidth;

  /// Uses slightly tighter horizontal padding inside compact control rows.
  final bool compact;

  /// Optional explicit minimum height (defaults to `48dp`).
  final double? height;

  /// Optional optical nudge for asymmetric icons (e.g., Play `+1.5dp` right).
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
    final double lipHeight;

    if (!enabled) {
      faceColor = t.surfaceRecessed;
      pressedColor = t.surfaceRecessed;
      lipColor = t.surfaceRecessed;
      foreground = t.inkMuted;
      lipHeight = 0.0;
    } else {
      switch (variant) {
        case KineticButtonVariant.primary:
          faceColor = t.accent;
          pressedColor = t.accentPressed;
          lipColor = t.accentEdge;
          foreground = t.onAccent;
          lipHeight = 2.0;
          break;
        case KineticButtonVariant.carbon:
          faceColor = t.instrumentSurface;
          pressedColor = t.instrumentWell;
          lipColor = t.carbonEdge;
          foreground = t.instrumentInkPrimary;
          lipHeight = 2.0;
          break;
        case KineticButtonVariant.danger:
          faceColor = t.dangerCta;
          pressedColor = const Color(0xFFA62424);
          lipColor = const Color(0xFF8C1D1D);
          foreground = const Color(0xFFFFFFFF);
          lipHeight = 2.0;
          break;
        case KineticButtonVariant.surface:
          faceColor = t.surfaceRecessed;
          pressedColor = t.surfacePressed;
          lipColor = t.hairline;
          foreground = t.inkPrimary;
          lipHeight = 1.5;
          break;
      }
    }

    final resolvedHeight = height ?? AppSpacing.buttonHeight;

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
            if (leading != null) ...<Widget>[
              Transform.translate(
                offset: iconOffset,
                child: IconTheme.merge(
                  data: IconThemeData(
                    size: compact ? 18 : 20,
                    color: foreground,
                  ),
                  child: leading!,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ] else if (icon != null) ...<Widget>[
              Transform.translate(
                offset: iconOffset,
                child: Icon(
                  icon,
                  size: compact ? 18 : 20,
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
                  fontSize: compact ? 14 : 15,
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
      border: BorderSide.none,
      borderRadius: radius,
      lipHeight: lipHeight,
      hapticDanger: variant == KineticButtonVariant.danger,
      splashColor: foreground.withValues(alpha: 0.14),
      highlightColor: foreground.withValues(alpha: 0.06),
      fullWidth: fullWidth,
      child: content,
    );
  }
}
