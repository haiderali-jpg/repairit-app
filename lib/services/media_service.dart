import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../engine/engine.dart';

/// Outcome status when capturing or selecting a photo.
enum MediaPickStatus {
  success,
  cancelled,
  permissionDenied,
  error,
}

/// Typed result returned by [MediaService] pick operations.
class MediaPickResult {
  /// Creates a media pick result.
  const MediaPickResult({
    required this.status,
    this.filePath,
    this.errorMessage,
  });

  /// Pick operation status.
  final MediaPickStatus status;

  /// Saved local thumbnail path inside app documents storage on success.
  final String? filePath;

  /// Plain-English failure reason when [status] is not [MediaPickStatus.success].
  final String? errorMessage;

  /// Convenience flag indicating a usable image path was saved.
  bool get isSuccess => status == MediaPickStatus.success && filePath != null;
}

/// Manages photo capture, gallery picking, thumbnail storage, and orphan cleanup.
class MediaService {
  /// Creates a media service with optional test overrides.
  MediaService({
    ImagePicker? picker,
    Future<Directory> Function()? documentsDirProvider,
  })  : _picker = picker ?? ImagePicker(),
        _documentsDirProvider =
            documentsDirProvider ?? getApplicationDocumentsDirectory;

  /// Subfolder under the app documents directory storing saved thumbnails.
  static const String thumbnailsFolderName = 'thumbnails';

  /// Default maximum image width requested from `image_picker`.
  static const double maxImageWidth = 1600;

  /// Default JPEG compression quality requested from `image_picker`.
  static const int imageQuality = 85;

  final ImagePicker _picker;
  final Future<Directory> Function() _documentsDirProvider;
  int _filenameSequence = 0;

  /// Captures a photo from the device camera and saves a local thumbnail copy.
  Future<MediaPickResult> pickFromCamera() {
    return _pick(ImageSource.camera);
  }

  /// Picks a photo from the device gallery and saves a local thumbnail copy.
  Future<MediaPickResult> pickFromGallery() {
    return _pick(ImageSource.gallery);
  }

  /// Copies [sourceFile] into `<documentsDir>/thumbnails/` and returns its path.
  Future<String> saveThumbnailFromFile(File sourceFile) async {
    final thumbDir = await _ensureThumbnailsDir();
    _filenameSequence++;
    final epochMs = DateTime.now().millisecondsSinceEpoch;
    final targetPath =
        '${thumbDir.path}${Platform.pathSeparator}thumb_${epochMs}_$_filenameSequence.jpg';
    final copied = await sourceFile.copy(targetPath);
    return copied.path;
  }

  /// Deletes [path] from disk only if it exists and is unused by [activeEntries].
  ///
  /// Missing files or permission issues are handled safely without throwing.
  Future<bool> deleteThumbnailIfUnused(
    String? path,
    List<RepairLogEntry> activeEntries,
  ) async {
    if (path == null || path.trim().isEmpty) return false;

    final target = path.trim();
    final stillReferenced = activeEntries.any(
      (entry) => entry.thumbnailPath?.trim() == target,
    );
    if (stillReferenced) return false;

    try {
      final file = File(target);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } on FileSystemException {
      return false;
    }
  }

  /// Safely deletes all saved thumbnail files from disk (used by reset data).
  Future<void> clearThumbnailsDirectory() async {
    try {
      final docsDir = await _documentsDirProvider();
      final thumbDir = Directory(
        '${docsDir.path}${Platform.pathSeparator}$thumbnailsFolderName',
      );
      if (await thumbDir.exists()) {
        await thumbDir.delete(recursive: true);
      }
    } on FileSystemException {
      // Ignore missing or busy filesystem entries during local data reset.
    }
  }

  Future<MediaPickResult> _pick(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: maxImageWidth,
        imageQuality: imageQuality,
      );

      if (picked == null) {
        return const MediaPickResult(
          status: MediaPickStatus.cancelled,
          errorMessage: 'No photo selected.',
        );
      }

      final savedPath = await saveThumbnailFromFile(File(picked.path));
      return MediaPickResult(
        status: MediaPickStatus.success,
        filePath: savedPath,
      );
    } on PlatformException catch (e) {
      if (_isPermissionDenied(e)) {
        final label = source == ImageSource.camera ? 'Camera' : 'Gallery';
        return MediaPickResult(
          status: MediaPickStatus.permissionDenied,
          errorMessage:
              '$label permission was denied. Use the symptom text box or Demo scenarios instead.',
        );
      }
      return MediaPickResult(
        status: MediaPickStatus.error,
        errorMessage: e.message ?? 'Could not open image picker.',
      );
    } on FileSystemException {
      return const MediaPickResult(
        status: MediaPickStatus.error,
        errorMessage: 'Could not save the selected photo locally.',
      );
    } catch (_) {
      return const MediaPickResult(
        status: MediaPickStatus.error,
        errorMessage: 'Unexpected error while selecting photo.',
      );
    }
  }

  Future<Directory> _ensureThumbnailsDir() async {
    final docsDir = await _documentsDirProvider();
    final thumbDir = Directory(
      '${docsDir.path}${Platform.pathSeparator}$thumbnailsFolderName',
    );
    if (!await thumbDir.exists()) {
      await thumbDir.create(recursive: true);
    }
    return thumbDir;
  }

  bool _isPermissionDenied(PlatformException error) {
    final code = error.code.toLowerCase();
    final message = (error.message ?? '').toLowerCase();
    return code.contains('permission') ||
        code.contains('access_denied') ||
        message.contains('permission') ||
        message.contains('denied');
  }
}
