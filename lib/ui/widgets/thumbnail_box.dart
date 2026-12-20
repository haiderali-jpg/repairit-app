import 'dart:io';

import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/repairit_tokens.dart';

/// Displays a saved `48x48` repair thumbnail framed in a concentric `10px`
/// recessed stone well, falling back safely to a muted Lucide icon when [path]
/// is null or no longer on disk.
class ThumbnailBox extends StatelessWidget {
  /// Creates a thumbnail preview box.
  const ThumbnailBox({
    super.key,
    required this.path,
  });

  /// Local filesystem thumbnail path, if saved.
  final String? path;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cleanPath = path?.trim();
    var fileExists = false;
    File? file;
    if (cleanPath != null && cleanPath.isNotEmpty) {
      try {
        final candidate = File(cleanPath);
        if (candidate.existsSync()) {
          file = candidate;
          fileExists = true;
        }
      } on FileSystemException {
        fileExists = false;
      }
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: t.surfaceRecessed,
        borderRadius: BorderRadius.circular(t.radiusControl),
        border: Border.all(color: t.hairline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: fileExists && file != null
          ? Image.file(
              file,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const _FallbackIcon(),
            )
          : const _FallbackIcon(),
    );
  }
}

class _FallbackIcon extends StatelessWidget {
  const _FallbackIcon();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: Icon(
        AppIcons.imageOff,
        size: AppIcons.size,
        color: t.inkMuted,
      ),
    );
  }
}
