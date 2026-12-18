import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marrowmind/modules/computer_vision/utils/crop_bounding_boxes_isolate.dart';
import 'package:marrowmind/modules/computer_vision/utils/detection_classification_isolate_service.dart';
import 'package:marrowmind/modules/home/domain/image_result.dart';
import 'package:marrowmind/modules/home/utils/providers.dart';
import 'package:marrowmind/modules/home/utils/store_results.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/read_image_size.dart';

import '../../shared/utils/theme.dart';
import 'decode_native_image.dart';

const int _classificationChunkSize = 64;

Future<List<String>> _classifyInChunks({
  required DetectionClassificationIsolateService service,
  required List<Uint8List> rgbPatches,
  required double imageRes,
}) async {
  if (rgbPatches.isEmpty) return const <String>[];

  final labels = <String>[];
  for (int start = 0; start < rgbPatches.length; start += _classificationChunkSize) {
    final end = (start + _classificationChunkSize < rgbPatches.length)
        ? start + _classificationChunkSize
        : rgbPatches.length;
    final chunk = rgbPatches.sublist(start, end);
    final chunkLabels = await service.classifyBytesByBatch(
      chunk,
      imageRes: imageRes,
    );
    labels.addAll(chunkLabels);
  }
  return labels;
}

/// Process captured image
Future<void> detectionClassificationPipeline({
  required XFile capturedImage,
  required WidgetRef ref,
  required double imageRes,
  required BuildContext context,
  required void Function(VoidCallback fn) setStateFn,
  required List<XFile> capturedImages,
  required List<bool> isProcessing,
  required Set<String> cancelled,
  required DetectionClassificationIsolateService detectionClassificationIsolateService,
  required Map<String, ImageResult> results,
  required String patientId,
  required String patientName,
  required CameraDescription camera,
}) async {

  final imgPath = capturedImage.path;
  if (cancelled.contains(imgPath)) return;

  /// Pass captured image
  final file = capturedImage;
  final imageFile = File(file.path);

  /// Store the width/height for the UI
  final size = await readImageSize(file.path);
  final selectedImageWidth = size.w;
  final selectedImageHeight = size.h;

  /// Decode image on MAIN isolate
  final encodedBytes = await imageFile.readAsBytes();
  final decodedImage = await decodeImageNative(encodedBytes);

  ref.read(imageProgressProvider(imgPath).notifier).state = '20%';
  ref.read(imageStatusProvider(imgPath).notifier).state = 'Detecting';

  /// Run inference in isolate
  try {
    /// 1) Run detection and await the List<DetectedObject>
    final detections =
        await detectionClassificationIsolateService.detect(decodedImage);

    if (cancelled.contains(imgPath)) return;

    /// 2) Serialize the detections to JSON maps
    final detJson = detections.map((d) => d.toJson()).toList();

    ref.read(imageProgressProvider(imgPath).notifier).state = '50%';
    ref.read(imageStatusProvider(imgPath).notifier).state = 'Cropping';

    /// 3) Build the CropArgs
    final args = CropArgs(
      decodedImage,
      detJson,
    );

    /// 4) Offload cropping to its own isolate
    final patchesMap = await compute(
      cropCells224Isolate, // top-level function
      args, // the serializable data it needs
    );

    final thumbnailsPatches = patchesMap['thumbnailPatches'] ?? const <Uint8List>[];
    final rgbPatches = patchesMap['RGBPatches'] ?? const <Uint8List>[];

    ref.read(imageProgressProvider(imgPath).notifier).state = '65%';
    ref.read(imageStatusProvider(imgPath).notifier).state = 'Classifying';

    if (cancelled.contains(imgPath)) return;

    /// 5) Classify in smaller chunks to reduce isolate-message and heap pressure
    final labels = await _classifyInChunks(
      service: detectionClassificationIsolateService,
      rgbPatches: rgbPatches,
      imageRes: imageRes
    );

    ref.read(imageProgressProvider(imgPath).notifier).state = '100%';
    ref.read(imageStatusProvider(imgPath).notifier).state = 'Complete';

    if (cancelled.contains(imgPath)) return;

    /// 6) Persist results to Isar
    final savedId = await saveCaptureToIsar(
      imagePath: imgPath,
      patientId: patientId,
      detections: detJson,
      classifications: labels,
    );

    /// 7) Cache results in memory for UI/navigation
    setStateFn(() {
      // mark this tile as finished
      final idx = capturedImages.indexOf(capturedImage);
      if (idx != -1 && idx < isProcessing.length) {
        isProcessing[idx] = false;
      }

      // check whether any image is still being processed
      final stillProcessing = isProcessing.any((p) => p);

      // only show snack bar when all images in the pipeline are processed
      if (!stillProcessing && context.mounted && idx != -1) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
                'All images processed',
                style: TextStyle(
                  color: kTextPrimary,
                  fontSize: Constants.fontSizeS,
                ),
            ),
            backgroundColor: kAccentSuccess,
            duration: const Duration(milliseconds: 1500),
          ),
        );
      }

      // bundle all outputs so the ResultsScreen can render without recomputation
      final imageResult = ImageResult(
        file: imageFile,
        width: selectedImageWidth,
        height: selectedImageHeight,
        detections: detections,
        thumbnailPatches: thumbnailsPatches,
        classifications: labels,
        patientId: patientId,
        roiId: savedId,
      );
      results[imgPath] = imageResult;

      ref.read(processedImagesProvider.notifier).state++;
    });

  } catch (e) {
    debugPrint('detectionClassificationPipeline failed for $imgPath: $e');
    ref.read(imageStatusProvider(imgPath).notifier).state = 'Error';
  }
}

