import 'dart:io';
import 'dart:typed_data';
import 'package:marrowmind/modules/home/domain/detected_object.dart';

/// Holds all data produced by the detection & classification pipeline:
///  [file]: the original image file
///  [width]/[height]: its decoded dimensions
///  [detections]: the list of detected bounding boxes
///  [thumbnailPatches]: UI-ready patch previews extracted from each box
///  [classifications]: the predicted labels for each patch
class ImageResult {
  final File file;
  final int width;
  final int height;
  final List<DetectedObject> detections;
  /// Encoded (JPEG/PNG) for UI rendering via Image.memory
  final List<Uint8List> thumbnailPatches;
  final List<String> classifications;
  final String patientId;
  /// needed to persist corrections in Isar
  final int roiId;

  ImageResult({
    required this.file,
    required this.width,
    required this.height,
    required this.detections,
    required this.thumbnailPatches,
    required this.classifications,
    required this.patientId,
    required this.roiId,
  });
}
