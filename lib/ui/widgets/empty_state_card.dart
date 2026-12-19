import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'ledger_card.dart';

/// Left-aligned utilitarian empty or no-match card with optional recovery CTA.
class EmptyStateCard extends StatelessWidget {
  /// Creates an empty state card.
  const EmptyStateCard({
    super.key,
    required this.title,
    required this.message,
    this.icon = AppIcons.info,
    this.actionLabel,
    this.onAction,
  });

  /// Short sentence-case heading.
  final String title;

  /// Plain-English explanation or next step.
  final String message;

  /// Uniform `20px` muted icon.
  final IconData icon;

  /// Optional outlined recovery button text.
  final String? actionLabel;

  /// Optional recovery action handler.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = context.appText;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: AppIcons.size, color: AppColors.inkMuted),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: text.sectionHeading),
          const SizedBox(height: AppSpacing.xs),
          Text(message, style: text.bodyCompact),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
