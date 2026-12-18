import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:marrowmind/modules/computer_vision/utils/crop_bounding_boxes_isolate.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/home/domain/detected_object.dart';
import 'package:marrowmind/modules/home/domain/image_result.dart';
import 'package:marrowmind/modules/shared/utils/read_image_size.dart';

import '../../home/utils/decode_native_image.dart';

Future<ImageResult> openStoredResult(BuildContext context, Roi roi) async {
  // access imagePath from the Roi collection in Isar
  final imageFile = File(roi.imagePath);
  if (!await imageFile.exists()) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Image file not found')),
    );
    throw FileSystemException('Image file not found', imageFile.path);
  }

  // Decode image on MAIN isolate
  final encodedBytes = await imageFile.readAsBytes();
  final decodedImage = await decodeImageNative(encodedBytes);

  // Decode/Parse JSON
  final detRaw = jsonDecode(roi.detectionsJson) as List<dynamic>;
  final detMaps = detRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  final labels = (jsonDecode(roi.classificationsJson) as List)
      .map((e) => e.toString())
      .toList();

  // Domain objects + dimensions
  final detections = detMaps.map(DetectedObject.fromJson).toList();

  final size = await readImageSize(imageFile.path);
  final width = size.w;
  final height = size.h;

  // Recreate patches for thumbnails
  // Crop patches in isolate too
  final args = CropArgs(decodedImage, detMaps);
  final patchesMap = await compute(cropCells224Isolate, args);

  final thumbnailsPatches = patchesMap['thumbnailPatches'] ?? const <Uint8List>[];

  return ImageResult(
    file: imageFile,
    width: width,
    height: height,
    detections: detections,
    thumbnailPatches: thumbnailsPatches,
    classifications: labels,
    patientId: roi.patientId,
    roiId: roi.id
  );
}
