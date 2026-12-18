import 'dart:io';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

import 'package:marrowmind/modules/computer_vision/utils/crop_bounding_boxes.dart';
import 'package:marrowmind/modules/home/domain/detected_object.dart';

/// Bundles all data needed by the isolate to perform cropping
/// Since `compute()` only accepts a single argument, we pack:
///  • [imagePath]: the filesystem path to the original image
///  • [detectionsJson]:   a serializable list of detection maps
class CropArgs {
  //final String imagePath;
  final img.Image decodedImage;
  final List<Map<String, dynamic>> detectionsJson;

  CropArgs(this.decodedImage, this.detectionsJson);
}

/// Top-level entrypoint for cropping in a background isolate
// /// Returns:
// /// {
// ///   'thumbnailPatches': List<Uint8List>,
// ///   'RGBPatches'  : List<Uint8List>,
// /// }
Future<Map<String, List<Uint8List>>> cropCells224Isolate(CropArgs args) async {
  //final file = File(args.decodedImage);
  final decodedImage = args.decodedImage;
  final dets = args.detectionsJson.map((j) => DetectedObject.fromJson(j)).toList();

  // Delegate actual cropping & encoding to the helper
  final cropped = await cropCells224(
    //imageFile: file,
    decodedImage: decodedImage,
    detections: dets,
    thumbJpgQuality: 80,
  );

  // Delegate actual cropping & encoding to the helper
  return {
    'thumbnailPatches': cropped.thumbnailPatches,
    'RGBPatches': cropped.RGBPatches,
  };
}
