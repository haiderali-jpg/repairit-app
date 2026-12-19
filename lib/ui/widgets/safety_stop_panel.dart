import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../engine/engine.dart';
import '../../services/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'ledger_card.dart';

/// Hard red Safety Stop gate rendered whenever a `danger` hazard is detected.
///
/// Triggers [HapticFeedback.heavyImpact] on display, hides DIY steps in parent
/// screens, and provides tap-to-call buttons for Rescue `1122` and Gas `1199`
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
    final result = await widget.emergencyCallService.callNumber(number);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = context.appText;

    return LedgerCard(
      color: AppColors.negativeTint,
      borderColor: AppColors.negative,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.xs),
                child: Icon(
                  AppIcons.danger,
                  size: AppIcons.size,
                  color: AppColors.negative,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Stop — safety hazard detected',
                  style: text.screenTitle.copyWith(color: AppColors.negative),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            widget.reason,
            style: text.body.copyWith(color: AppColors.inkPrimary),
          ),
          if (widget.warningText != null &&
              widget.warningText!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              widget.warningText!.trim(),
              style: text.bodyCompact.copyWith(color: AppColors.inkPrimary),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Do not attempt DIY repairs. Switch off the main breaker or gas valve only if safe to reach.',
            style: text.bodyCompact.copyWith(color: AppColors.negative),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _call(SafetyConstants.rescueEmergencyNumber),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.negative,
                foregroundColor: AppColors.accentInk,
              ),
              icon: const Icon(AppIcons.phone, size: AppIcons.size),
              label: const Text(
                'Call Rescue ${SafetyConstants.rescueEmergencyNumber}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _call(SafetyConstants.gasEmergencyNumber),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.negative,
                side: const BorderSide(color: AppColors.negative),
              ),
              icon: const Icon(AppIcons.phone, size: AppIcons.size),
              label: const Text(
                'Call Gas ${SafetyConstants.gasEmergencyNumber} (SNGPL / SSGC)',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          if (widget.onCopySummary != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: widget.onCopySummary,
              style: TextButton.styleFrom(foregroundColor: AppColors.negative),
              icon: const Icon(AppIcons.copy, size: AppIcons.size),
              label: const Text('Copy summary'),
            ),
          ],
        ],
      ),
    );
  }
}
