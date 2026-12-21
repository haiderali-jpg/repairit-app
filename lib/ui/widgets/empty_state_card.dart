import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';
import 'kinetic_button.dart';
import 'ledger_card.dart';

/// Calm empty or no-match state featuring a soft sky-tinted icon tile
/// (`#EBF3FC` / `#C7DCF7`) and tactile recovery button.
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

  /// Uniform Lucide icon rendered inside the Carbon Black squircle.
  final IconData icon;

  /// Optional recovery button label.
  final String? actionLabel;

  /// Optional recovery action handler.
  final VoidCallback? onAction;

  /// Renders Electric Orange [KineticButton] when true; otherwise surface bevel.
  final bool primaryAction;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.appText;

    return LedgerCard(
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: t.accentWash,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.accentBorder, width: 1.0),
            ),
            child: Center(
              child: Icon(icon, size: 22, color: t.accent),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: text.sectionHeading),
          const SizedBox(height: AppSpacing.xs),
          Text(message, style: text.bodyCompact),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            KineticButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: primaryAction
                  ? KineticButtonVariant.primary
                  : KineticButtonVariant.surface,
              fullWidth: false,
            ),
          ],
        ],
      ),
    );
  }
}
