import 'dart:typed_data';
import 'package:executorch_flutter/executorch_flutter.dart';
import 'package:image/image.dart' as img;

/// ExecuTorch classifier wrapper (output1 is what we care about).
/// Expected model:
/// - input0: float32 [1, 3, 224, 224] (CHW)
/// - input1: float32 [1, 1]          (imageRes)
/// - out1:   float32 [1, 33]
/// The model has 3 outputs, we are interested in output at index 1 as it is the MarrowMind output
class CellClassifierExecuTorch {
  ExecuTorchModel? _model;
  List<String> _labels = [];

  bool get isInitialized => _model != null && _labels.isNotEmpty;

  /// IMPORTANT: For isolates, prefer loading from BYTES (so we can send bytes from main isolate).
  Future<void> loadModelFromBytes(Uint8List modelBytes) async {
    _model = await ExecuTorchModel.loadFromBytes(modelBytes);
  }

  Future<void> loadLabelsFromList(List<String> labels) async {
    _labels = labels;
  }

  /// CHW float32 (flattened) for input0: [1,3,224,224]
  Float32List preprocessRGBToCHWFloat32(Uint8List rgb) {
    final height = 224;
    final width = 224;
    final imageDataCHW = Float32List(1 * 3 * height * width); // Allocate Float32List for image in CHW format: [batch, channels, height, width]
    final totalPixels = height * width; // Total pixels in one channel (height × width)

    // sanity (optional, but good for debugging)
    if (rgb.length != totalPixels * 3) {
      throw ArgumentError('Expected ${totalPixels * 3} bytes, got ${rgb.length}.');
    }

    final redBase = 0; // Red channel starts at index 0
    final greenBase = totalPixels; // Green channel starts after all red values
    final blueBase = 2 * totalPixels; // Blue channel starts after red + green values

    /// normalisation
    for (int pix = 0, j = 0; pix < totalPixels; pix++) {
      imageDataCHW[redBase + pix] = rgb[j++] / 255.0;
      imageDataCHW[greenBase + pix] = rgb[j++] / 255.0;
      imageDataCHW[blueBase + pix] = rgb[j++] / 255.0;
    }
    return imageDataCHW;
  }

  /// Forward pass and return OUTPUT1 (length=33).
  Future<List<double>> runInference(Float32List input0CHW, Float32List input1ImageRes) async {
    final model = _model!;

    final inputTensor0 = TensorData(
      shape: const [1, 3, 224, 224],
      dataType: TensorType.float32,
      data: input0CHW.buffer.asUint8List(),
      name: 'input0', // optional;
    );

    final inputTensor1 = TensorData(
      shape: const [1, 1],
      dataType: TensorType.float32,
      data: input1ImageRes.buffer.asUint8List(),
      name: 'input1',
    );

    final outputs = await model.forward([inputTensor0, inputTensor1]);

    // Extract the classification output tensor from all model outputs
    // We're looking for the tensor with shape [1, 33] which contains class probabilities
    final classificationTensor = outputs.firstWhere(
      (tensor) =>
          tensor.shape.length == 2 && // Must be 2D tensor
          tensor.shape[0] == 1 && // Batch size = 1
          tensor.shape[1] == 33, // Number of classes = 33
    );

    // Get raw bytes from the tensor (ExecuTorch stores data as Uint8List)
    final rawBytes = classificationTensor.data;

    // Convert raw bytes back to Float32List
    // Each 4 bytes represent one 32-bit float value
    final classLogits = rawBytes.buffer.asFloat32List();

    // Convert to regular Dart list and return
    // Returns 33 float values (one per class)
    return classLogits.toList();
  }

  /// Converts model output to a predicted cell type label
  /// Takes the raw model output (33 class scores) and returns the label
  /// of the class with the highest score (argmax operation)
  String postProcess(List<double> output) {
    // Find the class with the highest score
    // Start by assuming the first class has the max value
    double maxValue = output[0];
    int maxIndex = 0;

    // Check remaining classes to find the actual maximum
    for (int i = 1; i < output.length; i++) {
      if (output[i] > maxValue) {
        maxValue = output[i];
        maxIndex = i;
      }
    }

    // Map the index to its corresponding cell type label
    // e.g., index 2 → "Monocyte"
    return _labels[maxIndex];
  }

  Future<void> close() async {
    if (_model != null) {
      await _model!.dispose();
      _model = null;
    }
  }
}
