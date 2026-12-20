import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'ledger_card.dart';
import 'tactile_pressable.dart';

/// Editorial left-aligned empty or no-match card with a `48px` recessed stone
/// icon badge, calm concrete copy, and optional primary or secondary CTA.
class EmptyStateCard extends StatelessWidget {
  /// Creates an empty state card.
  const EmptyStateCard({
    super.key,
    required this.title,
    required this.message,
    this.icon = AppIcons.info,
    this.actionLabel,
    this.onAction,
    this.primaryAction = false,
  });

  /// Short sentence-case heading.
  final String title;

  /// Plain-English left-aligned explanation or next step.
  final String message;

  /// Uniform 1.5px Lucide icon displayed inside the 48px recessed stone badge.
  final IconData icon;

  /// Optional recovery button label.
  final String? actionLabel;

  /// Optional recovery action handler.
  final VoidCallback? onAction;

  /// Renders the single solid emerald primary CTA when true; otherwise hairline.
  final bool primaryAction;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return LedgerCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: t.surfaceRecessed,
              borderRadius: BorderRadius.circular(t.radiusButton),
              border: Border.all(color: t.hairline, width: 1),
            ),
            child: Center(
              child: Icon(icon, size: AppIcons.size, color: t.inkSecondary),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: text.sectionHeading),
          const SizedBox(height: AppSpacing.xs),
          Text(message, style: text.bodyCompact),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            TactilePressable(
              borderRadius: BorderRadius.circular(t.radiusButton),
              child: primaryAction
                  ? FilledButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        onAction!();
                      },
                      child: Text(actionLabel!),
                    )
                  : OutlinedButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        onAction!();
                      },
                      child: Text(actionLabel!),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
