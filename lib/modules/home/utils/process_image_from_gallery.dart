import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

Future<void> processImageFromGallery({
  required XFile rawImage,
  required void Function(VoidCallback fn) setStateFn,
  required List<XFile> capturedImages,
  required List<bool> isProcessing,
  required Future<void> Function(XFile) detectionClassificationPipeline,
}) async {
  // copy into app-owned folder
  final appDir = await getApplicationDocumentsDirectory();
  final capDir = Directory(path.join(appDir.path, 'captures'));
  if (!await capDir.exists()) await capDir.create(recursive: true);

  final ext = path.extension(rawImage.path).isEmpty
      ? '.jpg'
      : path.extension(rawImage.path);
  final filename = 'capture_${DateTime.now().millisecondsSinceEpoch}$ext';
  final newPath = path.join(capDir.path, filename);
  await File(rawImage.path).copy(newPath);

  // insert a tile at the top and mark as processing
  final capturedImage = XFile(newPath);
  setStateFn(() {
    capturedImages.insert(0, capturedImage);
    isProcessing.insert(0, true);
  });

  // trigger the detection & classification pipeline
  await detectionClassificationPipeline(capturedImage);
}
