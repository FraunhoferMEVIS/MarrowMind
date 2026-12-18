import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:image/image.dart' as img;

// Decodes compressed image bytes (JPEG, PNG, etc.) into a raw RGBA [img.Image]
// using Flutter's native codec — avoids pure-Dart JPEG parsing issues.
Future<img.Image> decodeImageNative(Uint8List compressedBytes) async {
  final codec = await ui.instantiateImageCodec(compressedBytes);
  final frame = await codec.getNextFrame();
  final uiImage = frame.image;

  // Extract raw RGBA pixels from the decoded frame.
  final rgbaByteData = await uiImage.toByteData(format: ui.ImageByteFormat.rawRgba);
  final rgbaBytes = rgbaByteData!.buffer.asUint8List();

  // Wrap the raw pixels into an img.Image so the rest of the pipeline
  // can use the image package's processing methods.
  return img.Image.fromBytes(
    width: uiImage.width,
    height: uiImage.height,
    bytes: rgbaBytes.buffer,
    format: img.Format.uint8,
    numChannels: 4,
  );
}