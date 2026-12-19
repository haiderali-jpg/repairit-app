import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Flat, shadow-free ledger surface container enforcing `DESIGN.md`.
///
/// Separate internal rows using `Divider(height: 1)` rather than nesting
/// another [LedgerCard] inside this widget.
class LedgerCard extends StatelessWidget {
  /// Creates a flat ledger card.
  const LedgerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color = AppColors.surface,
    this.borderColor = AppColors.divider,
    this.borderRadius = AppRadii.container,
  });

  /// Content displayed inside the card.
  final Widget child;

  /// Internal padding (defaults to `16px`).
  final EdgeInsetsGeometry padding;

  /// Surface background color (defaults to `#FFFFFF`).
  final Color color;

  /// 1px flat border color (defaults to `#E5E2DC`).
  final Color borderColor;

  /// Corner radius (`12px` container default, or `6px` for compact controls).
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: child,
    );
  }
}
