import 'package:flutter/material.dart';

import '../../engine/engine.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

/// Compact `6px`-radius badge used for safety levels, skill tags, log statuses,
/// and monospaced appliance error codes.
class StatusBadge extends StatelessWidget {
  /// Creates a custom status badge.
  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.borderColor,
    this.useMono = false,
  });

  /// Badge for [SafetyLevel] (`Safe`, `Caution`, `Danger`).
  factory StatusBadge.safety(SafetyLevel level, {Key? key}) {
    switch (level) {
      case SafetyLevel.safe:
        return StatusBadge(
          key: key,
          label: level.label,
          backgroundColor: AppColors.positiveTint,
          foregroundColor: AppColors.positive,
        );
      case SafetyLevel.caution:
        return StatusBadge(
          key: key,
          label: level.label,
          backgroundColor: AppColors.cautionTint,
          foregroundColor: AppColors.caution,
        );
      case SafetyLevel.danger:
        return StatusBadge(
          key: key,
          label: level.label,
          backgroundColor: AppColors.negativeTint,
          foregroundColor: AppColors.negative,
        );
    }
  }

  /// Neutral badge for [SkillTag].
  factory StatusBadge.skill(SkillTag tag, {Key? key}) {
    return StatusBadge(
      key: key,
      label: tag.label,
      backgroundColor: AppColors.canvas,
      foregroundColor: AppColors.inkSecondary,
      borderColor: AppColors.divider,
    );
  }

  /// Badge for [RepairLogStatus].
  factory StatusBadge.logStatus(RepairLogStatus status, {Key? key}) {
    switch (status) {
      case RepairLogStatus.fixedDiy:
        return StatusBadge(
          key: key,
          label: status.label,
          backgroundColor: AppColors.positiveTint,
          foregroundColor: AppColors.positive,
        );
      case RepairLogStatus.calledTech:
        return StatusBadge(
          key: key,
          label: status.label,
          backgroundColor: AppColors.cautionTint,
          foregroundColor: AppColors.caution,
        );
      case RepairLogStatus.inProgress:
        return StatusBadge(
          key: key,
          label: status.label,
          backgroundColor: AppColors.canvas,
          foregroundColor: AppColors.inkSecondary,
          borderColor: AppColors.divider,
        );
    }
  }

  /// Monospaced error code badge (for example, `E6`, `RED LOS`).
  factory StatusBadge.code(String code, {SafetyLevel? severity, Key? key}) {
    final isDanger = severity == SafetyLevel.danger;
    return StatusBadge(
      key: key,
      label: code,
      useMono: true,
      backgroundColor:
          isDanger ? AppColors.negativeTint : AppColors.canvas,
      foregroundColor:
          isDanger ? AppColors.negative : AppColors.inkPrimary,
      borderColor: isDanger ? AppColors.negative : AppColors.divider,
    );
  }

  /// Caution label badge (for example, `"Unverified AI suggestion"`).
  factory StatusBadge.caution(String label, {Key? key}) {
    return StatusBadge(
      key: key,
      label: label,
      backgroundColor: AppColors.cautionTint,
      foregroundColor: AppColors.caution,
      borderColor: AppColors.caution,
    );
  }

  /// Text rendered inside the badge.
  final String label;

  /// Background fill color.
  final Color backgroundColor;

  /// Text foreground color.
  final Color foregroundColor;

  /// Optional 1px border color.
  final Color? borderColor;

  /// Uses `IBM Plex Mono` tabular figures when true.
  final bool useMono;

  @override
  Widget build(BuildContext context) {
    final textStyle = useMono
        ? context.appText.monoCaptionBold.copyWith(color: foregroundColor)
        : context.appText.labelBold.copyWith(color: foregroundColor);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textStyle,
      ),
    );
  }
}
