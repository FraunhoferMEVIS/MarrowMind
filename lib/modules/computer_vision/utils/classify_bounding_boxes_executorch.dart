import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:image/image.dart' as img;
import 'package:marrowmind/modules/computer_vision/utils/cell_classifier_executorch.dart';

/// Adds a batch classification method to CellClassifierExecuTorch.
/// Reuses the already-initialized native model + labels.
/// Allows classifying multiple cell images at once
extension BatchClassifyExecuTorch on CellClassifierExecuTorch {
  /// Given a list of raw JPEG/PNG bytes (all 224×224),
  /// it runs each through the interpreter and returns the label strings
  static const double defaultImageRes = 0.1522;

  Future<List<String>> classifyRGBBatch(
    List<Uint8List> patches, {
    double imageRes = defaultImageRes,
  }) async {
    if (!isInitialized) {
      throw Exception("CellClassifierExecuTorch not initialized.");
    }

    final List<String> results = [];
    final imageResolution = Float32List.fromList([imageRes]); // [1] representing [1,1]

    // Process each image one by one
    for (final bytes in patches) {
      // preprocess -> CHW float32
      // Convert image to model input format
      final inputTensor = preprocessRGBToCHWFloat32(bytes);

      // run inference/AI model
      final output = await runInference(inputTensor, imageResolution);

      // post‑process
      // Get the predicted cell type
      final label = postProcess(output);
      results.add(label);
    }

    return results;
  }
}
