import 'dart:typed_data';
import 'dart:ui';
import 'package:image/image.dart' as img;

import 'package:executorch_flutter/executorch_flutter.dart';
import 'package:marrowmind/modules/home/domain/detected_object.dart';

class CellDetectorYolo11 {
  ExecuTorchModel? model;

  bool get isInitialized => model != null;
  static const int inputHeight = 3840;
  static const int inputWidth = 2176;
  static const int horizontalPadding = 8;
  static const double confThreshold = 0.25;
  static const double iouThreshold = 0.6;


  /// IMPORTANT: For isolates, prefer loading from BYTES (so we can send bytes from main isolate).
  Future<void> loadModelFromBytes(Uint8List modelBytes) async {
    model = await ExecuTorchModel.loadFromBytes(modelBytes);
  }

  /// Perform object detection on the given image
  Future<List<DetectedObject>> detectObjects(img.Image decodedImage) async {
    if (!isInitialized) {
      throw Exception("Interpreter not initialized");
    }

    // Pad 8 pixels on the left and right.
    // Original: 2160×3840
    // Model input: 2176×3840
    final paddedImage = padImageForModel(decodedImage);

    // Preprocess
    final input = preprocessImageCHWFloat32(paddedImage);

    // Run inference
    final output = await runInference(input);

    // Decode (thresholded)
    final rawDetections = decodeRawDetections(
      output,
      origW: decodedImage.width,
      origH: decodedImage.height,
    );

    // NMS
    final finalDetections = applyNms(
      rawDetections,
      iouThreshold: iouThreshold,
    );

    return finalDetections;
  }

  img.Image padImageForModel(img.Image image) {
    if (image.width != 2160 || image.height != 3840) {
      throw Exception(
        'Unexpected image size: '
            '${image.width}x${image.height}. '
            'Expected 2160x3840.',
      );
    }

    // Create the model-sized image.
    final padded = img.Image(
      width: inputWidth,
      height: inputHeight,
    );

    // Fill padding with black.
    img.fill(
      padded,
      color: img.ColorRgb8(0, 0, 0),
    );

    // Original image begins 8 pixels from the left.
    img.compositeImage(
      padded,
      image,
      dstX: horizontalPadding,
      dstY: 0,
    );

    return padded;
  }


  /// Convert `img.Image` to `Float32List` as required by the model
  /// We make this conversion so we can directly feed this image to our AI model
  Float32List preprocessImageCHWFloat32(img.Image image) {
    final height = image.height;
    final width = image.width;
    final imageDataCHW = Float32List(1 * 3 * height * width); // Allocate Float32List for image in CHW format: [batch, channels, height, width]
    final totalPixels = height * width; // Total pixels in one channel (height × width)

    final redBase = 0; // Red channel starts at index 0
    final greenBase = totalPixels; // Green channel starts after all red values
    final blueBase =
        2 * totalPixels; // Blue channel starts after red + green values

    int i = 0;
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final p = image.getPixel(x, y);
        imageDataCHW[redBase + i] = p.r / 255.0;
        imageDataCHW[greenBase + i] = p.g / 255.0;
        imageDataCHW[blueBase + i] = p.b / 255.0;
        i++;
      }
    }
    return imageDataCHW;
  }

  /// Run the inference using the interpreter
  Future<Float32List> runInference(Float32List input) async {
    // Create input tensor
    final inputTensor = TensorData(
      shape: const [1, 3, inputHeight, inputWidth],
      dataType: TensorType.float32,
      data: input.buffer.asUint8List(),
    );

    // Run the actual inference
    final outputs = await model!.forward([inputTensor]);

    // Take the first output tensor
    // as outputs.length = 1
    final output = outputs.first;

    // TensorData -> Float32List
    final bytes = output.data;
    final float32ListOutput = bytes.buffer.asFloat32List();

    return float32ListOutput;
  }

  /// converts raw AI model output into a list of detected cell bounding boxes.
  List<DetectedObject> decodeRawDetections(
      Float32List output, {
        required int origW,
        required int origH,
      }) {

    // Assuming output layout remains [1, 5, N].
    const int numBoxes = 171360;

    final detections = <DetectedObject>[];

    for (int b = 0; b < numBoxes; b++) {
      final conf = output[4 * numBoxes + b].toDouble();

      if (conf < confThreshold) {
        continue;
      }

      final cx = output[0 * numBoxes + b].toDouble();
      final cy = output[1 * numBoxes + b].toDouble();
      final w = output[2 * numBoxes + b].toDouble();
      final h = output[3 * numBoxes + b].toDouble();

      // Bounding box in padded MODEL coordinates
      double x1 = cx - w / 2.0;
      double y1 = cy - h / 2.0;
      double x2 = cx + w / 2.0;
      double y2 = cy + h / 2.0;

      // Remove the 8-pixel horizontal padding
      x1 -= horizontalPadding;
      x2 -= horizontalPadding;

      // Clamp to ORIGINAL image coordinates.
      x1 = x1.clamp(0.0, origW.toDouble());
      x2 = x2.clamp(0.0, origW.toDouble());
      y1 = y1.clamp(0.0, origH.toDouble());
      y2 = y2.clamp(0.0, origH.toDouble());

      // Ignore detections that existed only in the padding
      // or collapsed after clamping.
      if (x2 <= x1 || y2 <= y1) {
        continue;
      }

      detections.add(
        DetectedObject(
          label: 'cell',
          confidence: conf,
          boundingBox: Rect.fromLTRB(
            x1,
            y1,
            x2,
            y2,
          ),
        ),
      );
    }

    detections.sort(
          (a, b) => b.confidence.compareTo(a.confidence),
    );

    return detections;
  }

  double computeIoU(Rect a, Rect b) {
    final double interLeft = a.left > b.left ? a.left : b.left;
    final double interTop = a.top > b.top ? a.top : b.top;
    final double interRight = a.right < b.right ? a.right : b.right;
    final double interBottom = a.bottom < b.bottom ? a.bottom : b.bottom;

    final double interW = (interRight - interLeft).clamp(0.0, double.infinity);
    final double interH = (interBottom - interTop).clamp(0.0, double.infinity);
    final double interArea = interW * interH;

    final double areaA = a.width.clamp(0.0, double.infinity) *
        a.height.clamp(0.0, double.infinity);
    final double areaB = b.width.clamp(0.0, double.infinity) *
        b.height.clamp(0.0, double.infinity);

    final double unionArea = areaA + areaB - interArea;
    if (unionArea <= 0) return 0.0;

    return interArea / unionArea;
  }

  List<DetectedObject> applyNms(List<DetectedObject> detections, {required double iouThreshold}) {
    final kept = <DetectedObject>[];

    for (final candidate in detections) {
      bool keep = true;

      for (final selected in kept) {
        final iou = computeIoU(candidate.boundingBox, selected.boundingBox);
        if (iou > iouThreshold) {
          keep = false;
          break;
        }
      }

      if (keep) {
        kept.add(candidate);
      }
    }

    return kept;
  }
}
