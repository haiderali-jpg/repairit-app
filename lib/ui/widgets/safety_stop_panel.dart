import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../engine/engine.dart';
import '../../services/services.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'kinetic_button.dart';
import 'repairit_toast.dart';

/// High-contrast safety stop crimson (`#C53030`) + Midnight Slate (`#1F2937`)
/// gate rendered whenever a lethal `danger` hazard is detected.
///
/// Clearly distinct from brand Electric Orange so emergencies read instantly.
/// Triggers non-blocking `HapticFeedback.heavyImpact()` on mount and tap.
class SafetyStopPanel extends StatefulWidget {
  /// Creates a Hard Safety Stop panel.
  const SafetyStopPanel({
    super.key,
    required this.reason,
    required this.emergencyCallService,
    this.warningText,
    this.onCopySummary,
  });

  /// Specific hazard summary or matched keyword message.
  final String reason;

  /// Optional extra instruction from the guide.
  final String? warningText;

  /// Dialer launcher with automatic clipboard fallback.
  final EmergencyCallService emergencyCallService;

  /// Optional callback for copying a summary to share with emergency help.
  final VoidCallback? onCopySummary;

  @override
  State<SafetyStopPanel> createState() => _SafetyStopPanelState();
}

class _SafetyStopPanelState extends State<SafetyStopPanel> {
  @override
  void initState() {
    super.initState();
    unawaited(HapticFeedback.heavyImpact());
  }

  Future<void> _call(String number) async {
    unawaited(HapticFeedback.heavyImpact());
    final result = await widget.emergencyCallService.callNumber(number);
    if (!mounted) return;
    showRepairItToast(context, result.message, icon: AppIcons.phone);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;
    final radius = BorderRadius.circular(t.radiusCard);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: t.dangerWash,
        borderRadius: radius,
        border: Border.all(color: t.danger, width: 1.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: t.danger.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Midnight Slate + Crimson emergency header stripe
            Container(
              width: double.infinity,
              color: t.instrumentSurface,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: t.danger,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Icon(
                        AppIcons.shieldAlert,
                        size: 16,
                        color: t.onAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Safety stop · 220V / Gas',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelBold.copyWith(
                        color: t.instrumentInkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 3, width: double.infinity, color: t.danger),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Stop — safety hazard detected',
                    style: text.screenTitle.copyWith(color: t.danger),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    widget.reason,
                    style: text.body.copyWith(
                      color: t.inkPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (widget.warningText != null &&
                      widget.warningText!.trim().isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.warningText!.trim(),
                      style: text.bodyCompact.copyWith(color: t.inkPrimary),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Do not attempt DIY repairs. Switch off the main breaker or gas valve only if safe to reach.',
                    style: text.bodyCompact.copyWith(
                      color: t.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  KineticButton(
                    label:
                        'Call Rescue ${SafetyConstants.rescueEmergencyNumber}',
                    icon: AppIcons.phone,
                    variant: KineticButtonVariant.danger,
                    onPressed: () =>
                        _call(SafetyConstants.rescueEmergencyNumber),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  KineticButton(
                    label:
                        'Call Gas ${SafetyConstants.gasEmergencyNumber} (SNGPL / SSGC)',
                    icon: AppIcons.phone,
                    variant: KineticButtonVariant.surface,
                    onPressed: () => _call(SafetyConstants.gasEmergencyNumber),
                  ),
                  if (widget.onCopySummary != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    TextButton.icon(
                      onPressed: () {
                        unawaited(HapticFeedback.lightImpact());
                        widget.onCopySummary!();
                      },
                      style: TextButton.styleFrom(foregroundColor: t.danger),
                      icon: const Icon(AppIcons.copy, size: 18),
                      label: const Text('Copy summary'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
