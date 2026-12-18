import 'dart:async';
import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:marrowmind/modules/computer_vision/utils/cell_detector_yolo11.dart';
import 'package:marrowmind/modules/home/domain/detected_object.dart';

import 'cell_classifier_executorch.dart';
import 'classify_bounding_boxes_executorch.dart';
import 'package:image/image.dart' as img;

/// This class performs cell detection AND classification using isolates,
/// enabling heavy computation to run in the background.
/// This keeps the UI responsive and improves overall app performance
/// Only ONE persistent worker isolate is created
/// detect and classify calls send messages to the same worker
/// hence messages are handled sequentially within this class
class DetectionClassificationIsolateService {
  /// private constructor
  DetectionClassificationIsolateService._();

  /// With static this lives on the class and not on an object
  /// The class creates a single instance (object), no other class can make more
  /// Singleton Pattern
  static final DetectionClassificationIsolateService instance =
      DetectionClassificationIsolateService._();

  Isolate? _isolate; // holds the background worker
  SendPort? _sendPort; // for sending messages between isolates
  Future<void>? _initFuture;
  String? _detectPath, _classifyPath, _labelsPath; // remember asset paths to handle restart later
  Future<void>? _restartFuture;

  /// True once the isolate is up and model is loaded
  bool get isReady => _sendPort != null;

  /// Idempotent init: any number of calls returns the same Future,
  /// and never re-assigns _sendPort.
  Future<void> init({
    required String detectionModelAssetPath,
    required String classificationModelAssetPath,
    required String classificationLabelPath,
  }) {
    _detectPath = detectionModelAssetPath;
    _classifyPath = classificationModelAssetPath;
    _labelsPath  = classificationLabelPath;

    if (_initFuture != null) return _initFuture!;
    _initFuture = _spawnAndHandshake(
      detectionModelAssetPath,
      classificationModelAssetPath,
      classificationLabelPath,
    );
    return _initFuture!;
  }

  /// Restarts the isolate / background worker.
  /// - Ensures that only one restart is in progress at a time
  ///   by caching the [_restartFuture].
  /// - Once the restart completes, [_restartFuture] is reset to null
  ///   so future calls can restart again.
  Future<void> restart() {
    if (_restartFuture != null) return _restartFuture!;
    _restartFuture = _doRestart().whenComplete(() => _restartFuture = null);
    return _restartFuture!;
  }

  /// Actually performs the restart process.
  /// - Disposes the current isolate / resources.
  /// - Spawns a new isolate and establishes a handshake
  ///   using the provided model paths.
  Future<void> _doRestart() async {
    dispose();
    await _spawnAndHandshake(_detectPath!, _classifyPath!, _labelsPath!);
  }

  /// Pings the isolate to check if it is alive and responsive.
  /// - Sends a `'ping'` message along with a reply port.
  /// - Waits for a `'pong'` response within [timeout].
  /// - Returns `true` if the isolate responds in time,
  ///   otherwise `false`.
  Future<bool> ping({Duration timeout = const Duration(seconds: 2)}) async {
    if (_sendPort == null) return false;
    final receivePort = ReceivePort();
    _sendPort!.send({'type': 'ping', 'replyPort': receivePort.sendPort});
    try {
      final msg = await receivePort.first.timeout(timeout);
      receivePort.close();
      return msg == 'pong';
    } on TimeoutException {
      receivePort.close();
      return false;
    }
  }

  Future<void> _spawnAndHandshake(
    String detectionModelAssetPath,
    String classificationModelAssetPath,
    String classificationLabelPath,
  ) async {
    // 1) On the main isolate: load the model files from assets as raw bytes
    /// We then hand over the bytes to the worker isolate for interpreter initialization
    /// This is the required practice because asset loading must happen on the main isolate
    /// rootBundle.load is used to load from the main isolate
    final detectionData = await rootBundle.load(detectionModelAssetPath);
    final classificationData = await rootBundle.load(
      classificationModelAssetPath,
    );
    final detectionModelBytes = detectionData.buffer.asUint8List();
    final classificationModelBytes = classificationData.buffer.asUint8List();

    final labelText = await rootBundle.loadString(classificationLabelPath);
    final labels = labelText.trim().split('\n');

    // 2) Handshake port
    final receiverPort = ReceivePort(); // listens for messages from the isolate
    final completer = Completer<void>();
    late StreamSubscription streamSubscription;

    streamSubscription = receiverPort.listen((message) {
      if (message is SendPort) {
        // first handshake: isolate tells us where to send requests
        _sendPort = message;
        // send the model bytes
        _sendPort!.send({
          'type': 'init',
          'detect': detectionModelBytes,
          'classify': classificationModelBytes,
          'labels': labels,
        });
      } else if (message is Map<String, dynamic>) {
        // second handshake: ready or error
        if (message['ready'] == true) {
          completer.complete();
        } else if (message.containsKey('error')) {
          completer.completeError(Exception(message['error']));
        }
        streamSubscription.cancel();
        receiverPort.close();
      }
    });

    // 3) Spawn the isolate
    /// We're not calling _entryPoint here — just passing a reference to it.
    /// Isolate.spawn internally starts a new isolate and calls _entryPoint(message).
    /// The second argument (receiverPort.sendPort) is passed as the message.
    _isolate = await Isolate.spawn(_entryPoint, receiverPort.sendPort);

    // 4) Wait for ready / error
    return completer.future;
  }

  /// Entry point for the worker isolate.
  /// This isolate is responsible for:
  /// - Initializing ML models (detector + classifier).
  /// - Handling requests from the main isolate (init, ping, detect, classify).
  /// - Sending results or errors back to the main isolate via [SendPort].
  static void _entryPoint(SendPort mainSend) {
    /// a)  Port to receive both model bytes and detect requests
    // This will be the communication channel *into* this isolate.
    final port = ReceivePort();

    /// Send the port’s SendPort back to the main isolate as the first handshake,
    /// so the main isolate can start sending messages here.
    mainSend.send(port.sendPort);

    final CellDetectorYolo11 detector = CellDetectorYolo11();
    final CellClassifierExecuTorch classifier = CellClassifierExecuTorch();

    // Listen for messages sent from the main isolate
    port.listen((message) async {
      if (message is Map<String, dynamic> && message['type'] == 'init') {
        /// b) receive model bytes
        try {
          /// Inside the spawned worker isolate: initialize the interpreter with buffer
          /// We can’t use `fromAsset` here because the asset bundle isn’t available
          /// instead, we pass raw buffers (bytes).
          /// This runs on the worker isolate

          final detectionModelBytes = (message['detect'] as Uint8List);
          await detector.loadModelFromBytes(detectionModelBytes);

          final labels = (message['labels'] as List).cast<String>();
          final modelBytes = (message['classify'] as Uint8List);

          await classifier.loadModelFromBytes(modelBytes);
          await classifier.loadLabelsFromList(labels);

          /// Notify main isolate that everything is ready
          mainSend.send({'ready': true});
        } catch (e) {
          mainSend.send({'error': e.toString()});
        }

      } else if (message is Map<String, dynamic> &&
          message['type'] == 'ping') {
        /// Heartbeat request: reply immediately with "pong"
        final reply = message['replyPort'] as SendPort;
        reply.send('pong');

      } else if (message is Map<String, dynamic> &&
          message['type'] == 'detect') {

        /// c) DETECTION request
        final decodedImage = message['decodedImage'] as img.Image;
        final replyPort = message['replyPort'] as SendPort;

        try {
          // Perform object detection on the given decoded image
          final detectionResults = await detector.detectObjects(decodedImage);

          // Send back the detected objects as a list of JSON-serializable maps
          replyPort.send({'objects': detectionResults.map((d) => d.toJson()).toList()});
        } catch (e) {
          replyPort.send({'error': e.toString()});
        }

      } else if (message is Map<String, dynamic> &&
          message['type'] == 'classify') {
        /// d) CLASSIFICATION request
        final patches = (message['patches'] as List).cast<Uint8List>();
        final replyPort = message['replyPort'] as SendPort;

        // Receive resolution from main isolate
        final imageRes = (message['imageRes'] as num?)?.toDouble()
            ?? 0.1522;

        try {
          // Perform classification on the list of image byte patches
          final List<String> labels = await classifier.classifyRGBBatch(
            patches,
            imageRes: imageRes,
          );

          // Send back the list of predicted labels
          replyPort.send({'labels': labels});
        } catch (e) {
          replyPort.send({'error': e.toString()});
        }
      }
    });
  }

  /// Send an image-path; get back detected objects.
  Future<List<DetectedObject>> detect(img.Image image, {bool retry = false}) async {
    if (!isReady || !(await ping())) {
      await restart();
    }

    // Create a temporary port to receive the result from the worker isolate
    final receiverPort = ReceivePort();
    // Send a detection request to the worker isolate with:
    // - task type ('detect'),
    // - the image path to process,
    // - a reply port for sending back results
    _sendPort!.send({
      'type': 'detect',
      'decodedImage': image,
      'replyPort': receiverPort.sendPort,
    });

    // Wait for the first response from the worker isolate
    // A single reply per request is expected, so .first is sufficient
    Map res;

    try {
      res = await receiverPort.first.timeout(const Duration(seconds: 15)) as Map;
    } on TimeoutException {
      receiverPort.close();
      if (retry) rethrow; // already retried
      await restart();
      return detect(image, retry: true);
    } finally {
      // make sure to close even on success
      try {
        receiverPort.close();
      } catch (_) {}
    }

    if (res.containsKey('error')) {
      throw Exception(res['error']);
    }

    // Convert the list of JSON-like maps into a list of DetectedObject instances
    return (res['objects'] as List)
        .cast<Map<String, dynamic>>()
        .map(DetectedObject.fromJson)
        .toList();
  }

  /// Sends a batch of image patches (as byte arrays) to the worker isolate for classification
  /// Each patch is expected to represent a cropped image region
  /// The isolate performs inference and returns a list of predicted labels as strings
  /// Communication happens via a one-time SendPort/ReceivePort exchange
  Future<List<String>> classifyBytesByBatch(
      List<Uint8List> patches,  {
        bool retry = false,
        double imageRes = 0.1522,
      }) async {
    if (!isReady|| !(await ping())) await restart();

    // Create a temporary port to receive the result from the worker isolate
    final receiverPort = ReceivePort();
    // Send a classification request to the worker isolate with:
    // - task type ('classify'),
    // - the list of image patches as byte arrays,
    // - a reply port for receiving the result
    _sendPort!.send({
      'type': 'classify',
      'patches': patches,
      'imageRes': imageRes,
      'replyPort': receiverPort.sendPort,
    });

    // Wait for the first and only response from the worker isolate.
    // We expect a single reply per request, so .first is sufficient.
    Map res;
    try {
      res = await receiverPort.first.timeout(const Duration(seconds: 15)) as Map;
    } on TimeoutException {
      receiverPort.close();
      if (retry) rethrow;
      await restart();
      return classifyBytesByBatch(
          patches,
          retry: true,
          imageRes: imageRes,
      );
    } finally {
      try {
        receiverPort.close();
      } catch (_) {}
    }

    // Handle errors returned from the isolate
    if (res.containsKey('error')) {
      final err = res['error'];
      if (kDebugMode) {
        print('Detection isolate error: $err');
      }
      throw Exception(err);
    }

    // Parse and return the list of predicted labels from the response
    return (res['labels'] as List).cast<String>();
  }

  /// Kill and reset everything (rarely needed).
  void dispose() {
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _sendPort = null;
    _initFuture = null;
  }
}
