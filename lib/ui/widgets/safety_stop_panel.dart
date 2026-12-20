import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../engine/engine.dart';
import '../../services/services.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'ledger_card.dart';
import 'repairit_toast.dart';
import 'tactile_pressable.dart';

/// Unmistakable crimson Hard Safety Stop gate rendered whenever a `danger`
/// hazard is detected.
///
/// Triggers [HapticFeedback.heavyImpact] on display, hides DIY steps in parent
/// screens, and exposes tap-to-call buttons for Rescue `1122` and Gas `1199`
/// (SNGPL / SSGC 24/7) with automatic clipboard fallback.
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
    HapticFeedback.heavyImpact();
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

    return LedgerCard(
      color: t.dangerWash,
      borderColor: t.dangerBorder,
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: t.danger,
                  borderRadius: BorderRadius.circular(t.radiusControl),
                ),
                child: Center(
                  child: Icon(
                    AppIcons.shieldAlert,
                    size: AppIcons.size,
                    color: t.onAccent,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'HARD SAFETY STOP',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.eyebrow.copyWith(color: t.danger),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Stop — safety hazard detected',
                      style: text.sectionHeading.copyWith(color: t.danger),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: t.dangerBorder),
          const SizedBox(height: AppSpacing.md),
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
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TactilePressable(
            borderRadius: BorderRadius.circular(t.radiusButton),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _call(SafetyConstants.rescueEmergencyNumber),
                style: FilledButton.styleFrom(
                  backgroundColor: t.danger,
                  foregroundColor: t.onAccent,
                ),
                icon: const Icon(AppIcons.phone, size: AppIcons.size),
                label: const Text(
                  'Call Rescue ${SafetyConstants.rescueEmergencyNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TactilePressable(
            borderRadius: BorderRadius.circular(t.radiusButton),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _call(SafetyConstants.gasEmergencyNumber),
                style: OutlinedButton.styleFrom(
                  backgroundColor: t.surface,
                  foregroundColor: t.danger,
                  side: BorderSide(color: t.dangerBorder, width: 1),
                ),
                icon: const Icon(AppIcons.phone, size: AppIcons.size),
                label: const Text(
                  'Call Gas ${SafetyConstants.gasEmergencyNumber} (SNGPL / SSGC)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          if (widget.onCopySummary != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                widget.onCopySummary!();
              },
              style: TextButton.styleFrom(foregroundColor: t.danger),
              icon: const Icon(AppIcons.copy, size: 18),
              label: const Text('Copy summary'),
            ),
          ],
        ],
      ),
    );
  }
}
