import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

Future<void> processImagesFromZip({
  required String zipPath,
  required void Function(VoidCallback fn) setStateFn,
  required List<XFile> capturedImages,
  required List<bool> isProcessing,
  required Future<void> Function(XFile) detectionClassificationPipeline,
}) async {
  final zipFile = File(zipPath);
  if (!await zipFile.exists()) {
    debugPrint('Batch zip: file not found: $zipPath');
    return;
  }

  final appDir = await getApplicationDocumentsDirectory();

  final extractDir = Directory(
    path.join(
      appDir.path,
      'batch_import_${DateTime.now().microsecondsSinceEpoch}',
    ),
  );

  if (!await extractDir.exists()) {
    await extractDir.create(recursive: true);
  }

  try {
    final inputStream = InputFileStream(zipFile.path);
    final archive = ZipDecoder().decodeBuffer(inputStream);

    for (final file in archive) {
      final outputPath = path.join(extractDir.path, file.name);

      if (file.isFile) {
        final outFile = File(outputPath);
        await outFile.parent.create(recursive: true);
        await outFile.writeAsBytes(file.content as List<int>);
      } else {
        await Directory(outputPath).create(recursive: true);
      }
    }

    final allowedExtensions = <String>{'.jpg', '.jpeg', '.png'};

    final extractedFiles = await extractDir
        .list(recursive: true, followLinks: false)
        .where((entity) => entity is File)
        .cast<File>()
        .where((file) {
      final ext = path.extension(file.path).toLowerCase();
      return allowedExtensions.contains(ext);
    })
        .toList();

    extractedFiles.sort(
          (a, b) => path.basename(a.path).toLowerCase().compareTo(
        path.basename(b.path).toLowerCase(),
      ),
    );

    debugPrint('Batch zip: found ${extractedFiles.length} images');

    if (extractedFiles.isEmpty) {
      debugPrint('Batch zip: no supported images found after extraction');
      return;
    }

    final capDir = Directory(path.join(appDir.path, 'captures'));
    if (!await capDir.exists()) {
      await capDir.create(recursive: true);
    }

    var counter = 0;
    for (final file in extractedFiles) {
      try {
        final ext = path.extension(file.path).toLowerCase();
        final filename =
            'capture_${DateTime.now().microsecondsSinceEpoch}_${counter++}$ext';
        final newPath = path.join(capDir.path, filename);

        await file.copy(newPath);

        final capturedImage = XFile(newPath);

        setStateFn(() {
          capturedImages.insert(0, capturedImage);
          isProcessing.insert(0, true);
        });

        debugPrint('Batch zip: queued ${capturedImage.path}');
        await detectionClassificationPipeline(capturedImage);
      } catch (e, st) {
        debugPrint('Batch zip: failed for ${file.path}');
        debugPrint('Batch zip: error = $e');
        debugPrint('$st');
      }
    }
  } catch (e, st) {
    debugPrint('Batch zip: extraction failed');
    debugPrint('Batch zip: error = $e');
    debugPrint('$st');
  }
}