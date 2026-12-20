import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/repairit_tokens.dart';

/// Centered `36x4px` warm stone drag handle for modal bottom sheets (`20px`
/// top corner radius).
class SheetDragHandle extends StatelessWidget {
  /// Creates a sheet drag handle.
  const SheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.md),
      child: Center(
        child: Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: t.surfacePressed,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
    );
  }
}
