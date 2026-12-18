import 'dart:io';
import 'dart:ui' as ui;

/// Reads and returns the dimensions of an image file without fully decoding it.
Future<({int w, int h})> readImageSize(String path) async {
  final bytes = await File(path).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final res = (w: image.width, h: image.height);
  image.dispose();
  return res;
}