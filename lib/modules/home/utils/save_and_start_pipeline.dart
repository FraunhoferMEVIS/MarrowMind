import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:marrowmind/modules/home/utils/feedback_widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

Future<void> saveAndStartPipeline({
  required XFile rawImage,
  required List<XFile> capturedImages,
  required List<bool> isProcessing,
  required BuildContext context,
  required void Function(VoidCallback fn) setStateFn,
  required Future<void> Function(XFile) detectionClassificationPipeline,
}) async {

  // move to app directory
  final appDir = await getApplicationDocumentsDirectory();
  final capDir = Directory(path.join(appDir.path, 'captures'));
  if (!await capDir.exists()) {
    await capDir.create(recursive: true);
  }
  final filename = 'capture_${DateTime.now().millisecondsSinceEpoch}.jpg';
  final newPath = path.join(capDir.path, filename);
  await File(rawImage.path).copy(newPath);

  // insert at front
  final capturedImage = XFile(newPath);
  setStateFn(() {
    capturedImages.insert(0, capturedImage);
    isProcessing.insert(0, true);
  });
  ScaffoldMessenger.of(context).showSnackBar(captureSnackBar);

  // trigger the detection & classification pipeline
  await detectionClassificationPipeline(capturedImage);
}
