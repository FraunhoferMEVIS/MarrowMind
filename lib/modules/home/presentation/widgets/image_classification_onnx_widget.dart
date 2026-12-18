import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:onnxruntime/onnxruntime.dart';

class ImageClassificationOnnx extends StatefulWidget {
  const ImageClassificationOnnx({super.key});

  @override
  State<ImageClassificationOnnx> createState() =>
      _ImageClassificationOnnxState();
}

class _ImageClassificationOnnxState extends State<ImageClassificationOnnx> {
  @override
  void initState() {
    initModel();
    super.initState();
  }

  Future<void> initModel() async {
    //Load model
    try {
      OrtEnv.instance.init();
      final sessionOptions = OrtSessionOptions();
      const assetFileName = 'assets/classification_model.onnx';
      final rawAssetFile = await rootBundle.load(assetFileName);
      final bytes = rawAssetFile.buffer.asUint8List();
      final session = OrtSession.fromBuffer(bytes, sessionOptions);

      if (kDebugMode) {
        print("asset loaded successfully!");
      }
    } catch (e) {
      if (kDebugMode) {
        print("asset could not be loaded $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Text("Load onnx model"),
    );
  }
}
