import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:marrowmind/modules/home/domain/detected_object.dart';
import 'dart:math' as math;

/// Given an original image file and a list of detections (with boundingBox
/// in original‐image pixels), returns a list of 224×224 RGB byte patches
/// centered on each detected box and a list of 224×224 JPEG byte patches centered
/// each detected box.

class CroppedPatches {
  final List<Uint8List> thumbnailPatches; // UI
  final List<Uint8List> RGBPatches; // model
  const CroppedPatches({
    required this.thumbnailPatches,
    required this.RGBPatches,
  });
}

Future<CroppedPatches> cropCells224({
  required img.Image decodedImage,
  required List<DetectedObject> detections,
  int thumbJpgQuality = 80,
}) async {

  // collect all the cropped pieces here
  final thumbnailPatches = <Uint8List>[];
  final RGBPatches = <Uint8List>[];

  // Loop through each detected object.
  for (var detection in detections) {
    /// Grab its bounding box (in original‐image coordinates).
    final box = detection.boundingBox;

    /// Add breathing room around the detection so the classifier can see
    /// surrounding context (e.g., cell membrane, neighboring structures).
    /// Padding is ~12% of the larger dimension, with a minimum of 12px.
    final double base = math.max(box.width, box.height);
    final int pad = math.max(12, (base * 0.12).round()); // ~12% halo, min 12px

    /// Expand bounding box by padding in all directions
    double x0 = box.left - pad;
    double y0 = box.top - pad;
    double x1 = box.right + pad;
    double y1 = box.bottom + pad;

    /// Detection boxes may be rectangular. To avoid distortion when resizing
    /// to 224×224, we expand the shorter dimension to match the longer one,
    /// keeping the detection centered.
    final double w = x1 - x0;
    final double h = y1 - y0;
    final double side = math.max(w, h);

    /// Calculate center point
    final double cx = (x0 + x1) / 2.0;
    final double cy = (y0 + y1) / 2.0;

    /// Rebuild as square centered at (cx, cy)
    x0 = cx - side / 2;
    x1 = cx + side / 2;
    y0 = cy - side / 2;
    y1 = cy + side / 2;

    /// Prevent coordinates from extending beyond the original image bounds.
    /// Use floor/ceil to convert to integer pixel coordinates.
    int ix0 = x0.floor().clamp(0, decodedImage.width - 1);
    int iy0 = y0.floor().clamp(0, decodedImage.height - 1);
    int ix1 = x1.ceil().clamp(0, decodedImage.width);
    int iy1 = y1.ceil().clamp(0, decodedImage.height);

    /// Calculate final crop dimensions
    final cw = ix1 - ix0;
    final ch = iy1 - iy0;
    if (cw <= 1 || ch <= 1) continue;

    /// Extract the region from the original image
    img.Image patch = img.copyCrop(decodedImage, x: ix0, y: iy0, width: cw, height: ch);

    /// Resize to standard 224×224 input size for classification models
    patch = img.copyResize(patch, width: 224, height: 224);

    /// UI thumbnail bytes (encoded)
    thumbnailPatches.add(
        Uint8List.fromList(img.encodeJpg(patch, quality: thumbJpgQuality)));

    /// Extract RGB bytes (224*224*3)
    final rgb = Uint8List(224 * 224 * 3);
    int j = 0;
    for (int y = 0; y < 224; y++) {
      for (int x = 0; x < 224; x++) {
        final p = patch.getPixel(x, y);
        rgb[j++] = p.r.toInt();
        rgb[j++] = p.g.toInt();
        rgb[j++] = p.b.toInt();
      }
    }

    RGBPatches.add(rgb);
  }

  // Return all of the 224×224 patches.
  return CroppedPatches(
    thumbnailPatches: thumbnailPatches,
    RGBPatches: RGBPatches,
  );
}
