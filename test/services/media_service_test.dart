import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:repairit/engine/engine.dart';
import 'package:repairit/services/services.dart';

void main() {
  late Directory tempRoot;
  late Directory docsDir;
  late MediaService mediaService;

  setUp(() {
    tempRoot = Directory.systemTemp.createTempSync('repairit_media_');
    docsDir = Directory('${tempRoot.path}${Platform.pathSeparator}docs')
      ..createSync(recursive: true);
    mediaService = MediaService(
      documentsDirProvider: () async => docsDir,
    );
  });

  tearDown(() {
    if (tempRoot.existsSync()) {
      tempRoot.deleteSync(recursive: true);
    }
  });

  test('saveThumbnailFromFile copies image into thumbnails directory', () async {
    final source = File('${tempRoot.path}${Platform.pathSeparator}input.jpg')
      ..writeAsBytesSync(<int>[10, 20, 30, 40]);

    final savedPath = await mediaService.saveThumbnailFromFile(source);
    final savedFile = File(savedPath);

    expect(savedFile.existsSync(), isTrue);
    expect(savedPath, contains(MediaService.thumbnailsFolderName));
    expect(savedFile.readAsBytesSync(), <int>[10, 20, 30, 40]);
  });

  test('deleteThumbnailIfUnused deletes orphaned file and protects active one', () async {
    final source = File('${tempRoot.path}${Platform.pathSeparator}input.jpg')
      ..writeAsBytesSync(<int>[1, 2, 3]);
    final savedPath = await mediaService.saveThumbnailFromFile(source);

    final activeEntry = RepairLogEntry(
      id: 'active_1',
      guideId: 'ont_red_los_blinking',
      guideTitle: 'ONT red LOS',
      category: 'Internet & Routers',
      status: RepairLogStatus.inProgress,
      tickedSteps: const <int>[1],
      notes: '',
      thumbnailPath: savedPath,
      savedAt: DateTime.utc(2026, 12, 19),
    );

    // Still referenced by activeEntry -> must NOT delete.
    final deletedWhenUsed = await mediaService.deleteThumbnailIfUnused(
      savedPath,
      <RepairLogEntry>[activeEntry],
    );
    expect(deletedWhenUsed, isFalse);
    expect(File(savedPath).existsSync(), isTrue);

    // No longer referenced -> must delete cleanly.
    final deletedWhenOrphan = await mediaService.deleteThumbnailIfUnused(
      savedPath,
      const <RepairLogEntry>[],
    );
    expect(deletedWhenOrphan, isTrue);
    expect(File(savedPath).existsSync(), isFalse);
  });

  test('deleteThumbnailIfUnused handles null and missing paths safely', () async {
    expect(
      await mediaService.deleteThumbnailIfUnused(null, const <RepairLogEntry>[]),
      isFalse,
    );
    expect(
      await mediaService.deleteThumbnailIfUnused(
        '${docsDir.path}${Platform.pathSeparator}missing.jpg',
        const <RepairLogEntry>[],
      ),
      isFalse,
    );
  });
}
