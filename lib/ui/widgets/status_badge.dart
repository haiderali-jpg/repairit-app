import 'package:flutter/material.dart';

import '../../engine/engine.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';

/// Soft, easy-on-the-eyes semantic badge for safety levels, difficulty tags,
/// log statuses, and monospaced error code plaques (`JetBrainsMono` tabular).
class StatusBadge extends StatelessWidget {
  /// Creates a custom status badge.
  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.borderColor,
    this.useMono = false,
    this.icon,
  });

  /// Semantic badge for [SafetyLevel] (`Safe`, `Caution`, `Danger`).
  factory StatusBadge.safety(SafetyLevel level, {Key? key}) {
    const t = RepairItTokens.light;
    switch (level) {
      case SafetyLevel.safe:
        return StatusBadge(
          key: key,
          label: level.label,
          backgroundColor: t.safeWash,
          foregroundColor: t.safe,
          borderColor: t.safeBorder,
        );
      case SafetyLevel.caution:
        return StatusBadge(
          key: key,
          label: level.label,
          backgroundColor: t.cautionWash,
          foregroundColor: t.caution,
          borderColor: t.cautionBorder,
        );
      case SafetyLevel.danger:
        return StatusBadge(
          key: key,
          label: level.label,
          backgroundColor: t.dangerWash,
          foregroundColor: t.danger,
          borderColor: t.dangerBorder,
        );
    }
  }

  /// Soft neutral badge for [SkillTag].
  factory StatusBadge.skill(SkillTag tag, {Key? key}) {
    const t = RepairItTokens.light;
    return StatusBadge(
      key: key,
      label: tag.label,
      backgroundColor: t.surfaceRecessed,
      foregroundColor: t.inkSecondary,
      borderColor: t.hairline,
    );
  }

  /// Semantic badge for [RepairLogStatus].
  factory StatusBadge.logStatus(RepairLogStatus status, {Key? key}) {
    const t = RepairItTokens.light;
    switch (status) {
      case RepairLogStatus.fixedDiy:
        return StatusBadge(
          key: key,
          label: status.label,
          backgroundColor: t.safeWash,
          foregroundColor: t.safe,
          borderColor: t.safeBorder,
        );
      case RepairLogStatus.calledTech:
        return StatusBadge(
          key: key,
          label: status.label,
          backgroundColor: t.accentWash,
          foregroundColor: t.accentPressed,
          borderColor: t.accentBorder,
        );
      case RepairLogStatus.inProgress:
        return StatusBadge(
          key: key,
          label: status.label,
          backgroundColor: t.surfaceRecessed,
          foregroundColor: t.inkSecondary,
          borderColor: t.hairline,
        );
    }
  }

  /// High-clarity monospaced error code plaque (e.g., `E6`, `RED LOS`).
  factory StatusBadge.code(String code, {SafetyLevel? severity, Key? key}) {
    const t = RepairItTokens.light;
    final isDanger = severity == SafetyLevel.danger;
    return StatusBadge(
      key: key,
      label: code,
      useMono: true,
      backgroundColor: isDanger ? t.danger : t.instrumentSurface,
      foregroundColor: t.onAccent,
    );
  }

  /// Gentle caution label badge (e.g., `"Unverified AI suggestion"`).
  factory StatusBadge.caution(String label, {Key? key}) {
    const t = RepairItTokens.light;
    return StatusBadge(
      key: key,
      label: label,
      backgroundColor: t.cautionWash,
      foregroundColor: t.caution,
      borderColor: t.cautionBorder,
    );
  }

  /// Subtle recessed technical telemetry chip (e.g., `220V`, `15 min`).
  factory StatusBadge.spec(String label, {IconData? icon, Key? key}) {
    const t = RepairItTokens.light;
    return StatusBadge(
      key: key,
      label: label,
      useMono: true,
      icon: icon,
      backgroundColor: t.surfaceRecessed,
      foregroundColor: t.inkSecondary,
      borderColor: t.hairline,
    );
  }

  /// Text rendered inside the badge.
  final String label;

  /// Background fill color.
  final Color backgroundColor;

  /// Text and icon foreground color.
  final Color foregroundColor;

  /// Optional `1px` border color.
  final Color? borderColor;

  /// Uses `JetBrainsMono` tabular figures when true (error codes & counters).
  final bool useMono;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final textStyle = useMono
        ? context.appText.monoCaptionBold.copyWith(color: foregroundColor)
        : context.appText.labelBold.copyWith(color: foregroundColor);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.0)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
        ],
      ),
    );
  }
}
