import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/repairit_tokens.dart';

/// Shows a calm floating dark-ink rounded toast matching RepairIt's instrument
/// language, replacing default boxy Material SnackBars.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showRepairItToast(
  BuildContext context,
  String message, {
  IconData? icon,
  Duration duration = const Duration(seconds: 3),
  SnackBarAction? action,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final t = context.tokens;
  final text = context.appText;

  messenger.hideCurrentSnackBar();
  return messenger.showSnackBar(
    SnackBar(
      duration: duration,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: t.inkPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(t.radiusButton),
        side: BorderSide(color: t.surface.withValues(alpha: 0.08), width: 1),
      ),
      action: action,
      content: Row(
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 18, color: t.accentWash),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Text(
              message,
              style: text.bodyCompact.copyWith(
                color: t.canvas,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
