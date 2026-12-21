import 'package:flutter/material.dart';

import '../../engine/engine.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';

enum _StatusBadgeTone {
  custom,
  safe,
  caution,
  danger,
  neutral,
  accentWash,
  code,
  codeDanger,
}

/// Dynamic Light/Dark Material 3 status pill for safety levels, log statuses,
/// source labels (`Offline Guide` / `AI Assisted` / `Demo Mode`), and tabular
/// error code plaques (`JetBrainsMono`).
class StatusBadge extends StatelessWidget {
  /// Creates a custom status badge.
  const StatusBadge({
    super.key,
    required this.label,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
    this.useMono = false,
    this.icon,
  }) : _tone = _StatusBadgeTone.custom;

  const StatusBadge._tone({
    super.key,
    required this.label,
    required _StatusBadgeTone tone,
    this.useMono = false,
    this.icon,
  })  : _tone = tone,
        backgroundColor = null,
        foregroundColor = null,
        borderColor = null;

  /// Semantic pill for [SafetyLevel] (`Safe`, `Caution`, `Danger`).
  factory StatusBadge.safety(SafetyLevel level, {Key? key}) {
    switch (level) {
      case SafetyLevel.safe:
        return StatusBadge._tone(
          key: key,
          label: level.label,
          tone: _StatusBadgeTone.safe,
        );
      case SafetyLevel.caution:
        return StatusBadge._tone(
          key: key,
          label: level.label,
          tone: _StatusBadgeTone.caution,
        );
      case SafetyLevel.danger:
        return StatusBadge._tone(
          key: key,
          label: level.label,
          tone: _StatusBadgeTone.danger,
        );
    }
  }

  /// Soft neutral badge for [SkillTag].
  factory StatusBadge.skill(SkillTag tag, {Key? key}) {
    return StatusBadge._tone(
      key: key,
      label: tag.label,
      tone: _StatusBadgeTone.neutral,
    );
  }

  /// Semantic badge for [RepairLogStatus].
  factory StatusBadge.logStatus(RepairLogStatus status, {Key? key}) {
    switch (status) {
      case RepairLogStatus.fixedDiy:
        return StatusBadge._tone(
          key: key,
          label: status.label,
          tone: _StatusBadgeTone.safe,
        );
      case RepairLogStatus.calledTech:
        return StatusBadge._tone(
          key: key,
          label: status.label,
          tone: _StatusBadgeTone.accentWash,
        );
      case RepairLogStatus.inProgress:
        return StatusBadge._tone(
          key: key,
          label: status.label,
          tone: _StatusBadgeTone.neutral,
        );
    }
  }

  /// High-clarity monospaced error code plaque (e.g., `E6`, `RED LOS`).
  factory StatusBadge.code(String code, {SafetyLevel? severity, Key? key}) {
    return StatusBadge._tone(
      key: key,
      label: code,
      useMono: true,
      tone: severity == SafetyLevel.danger
          ? _StatusBadgeTone.codeDanger
          : _StatusBadgeTone.code,
    );
  }

  /// Subtle tonal source pill (e.g., `Offline Guide`, `AI Assisted`, `Demo Mode`).
  factory StatusBadge.source(String label, {IconData? icon, Key? key}) {
    return StatusBadge._tone(
      key: key,
      label: label,
      icon: icon,
      tone: _StatusBadgeTone.accentWash,
    );
  }

  /// Caution label badge (e.g., `"Unverified AI suggestion"`).
  factory StatusBadge.caution(String label, {Key? key}) {
    return StatusBadge._tone(
      key: key,
      label: label,
      tone: _StatusBadgeTone.caution,
    );
  }

  /// Subtle recessed technical chip (e.g., `220V`, `15 min`).
  factory StatusBadge.spec(String label, {IconData? icon, Key? key}) {
    return StatusBadge._tone(
      key: key,
      label: label,
      useMono: true,
      icon: icon,
      tone: _StatusBadgeTone.neutral,
    );
  }

  final _StatusBadgeTone _tone;

  /// Text rendered inside the badge.
  final String label;

  /// Optional explicit background fill color (for custom tone).
  final Color? backgroundColor;

  /// Optional explicit foreground color (for custom tone).
  final Color? foregroundColor;

  /// Optional explicit `1dp` border color (for custom tone).
  final Color? borderColor;

  /// Uses `JetBrainsMono` tabular figures when true.
  final bool useMono;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final Color bg;
    final Color fg;
    final Color? border;
    final double radius;

    switch (_tone) {
      case _StatusBadgeTone.safe:
        bg = t.safeWash;
        fg = t.safe;
        border = null;
        radius = 999.0;
        break;
      case _StatusBadgeTone.caution:
        bg = t.cautionWash;
        fg = t.caution;
        border = null;
        radius = 999.0;
        break;
      case _StatusBadgeTone.danger:
        bg = t.dangerWash;
        fg = t.onDangerWash;
        border = null;
        radius = 999.0;
        break;
      case _StatusBadgeTone.neutral:
        bg = t.surfaceRecessed;
        fg = t.inkSecondary;
        border = null;
        radius = 999.0;
        break;
      case _StatusBadgeTone.accentWash:
        bg = t.accentWash;
        fg = t.onAccentWash;
        border = null;
        radius = 999.0;
        break;
      case _StatusBadgeTone.code:
        bg = t.instrumentSurface;
        fg = t.instrumentInkPrimary;
        border = t.instrumentBorder;
        radius = 10.0;
        break;
      case _StatusBadgeTone.codeDanger:
        bg = t.dangerCta;
        fg = const Color(0xFFFFFFFF);
        border = null;
        radius = 10.0;
        break;
      case _StatusBadgeTone.custom:
        bg = backgroundColor ?? t.surfaceRecessed;
        fg = foregroundColor ?? t.inkSecondary;
        border = borderColor;
        radius = 999.0;
        break;
    }

    final textStyle = useMono
        ? context.appText.monoCaptionBold.copyWith(color: fg)
        : context.appText.labelBold.copyWith(color: fg);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: border != null ? Border.all(color: border, width: 1.0) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: fg),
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
