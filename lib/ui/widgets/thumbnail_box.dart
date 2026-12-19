import 'dart:io';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';

/// Displays a saved `48x48` repair thumbnail, falling back safely to a muted
/// icon when [path] is null or the file no longer exists on disk.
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
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.divider),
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
    return const Center(
      child: Icon(
        AppIcons.imageOff,
        size: AppIcons.size,
        color: AppColors.inkMuted,
      ),
    );
  }
}
