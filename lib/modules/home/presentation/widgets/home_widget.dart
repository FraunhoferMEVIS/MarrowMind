import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:marrowmind/modules/computer_vision/utils/detection_classification_isolate_service.dart';
import 'package:marrowmind/modules/home/domain/image_result.dart';
import 'package:marrowmind/modules/home/presentation/widgets/camera_lifecycle.dart';
import 'package:marrowmind/modules/home/presentation/widgets/confirm_abort_dialog.dart';
import 'package:marrowmind/modules/home/utils/detection_classification_pipeline.dart';
import 'package:marrowmind/modules/home/utils/process_from_zip.dart';
import 'package:marrowmind/modules/home/utils/save_and_start_pipeline.dart';
import 'package:marrowmind/modules/home/presentation/widgets/capture_screen_content.dart';
import 'package:marrowmind/modules/home/utils/delete_images.dart';
import 'package:marrowmind/modules/home/utils/process_image_from_gallery.dart';
import 'package:marrowmind/modules/home/utils/providers.dart';
import 'package:marrowmind/modules/patient/presentation/screens/patient_list_screen.dart';
import 'package:marrowmind/modules/results/presentation/screens/case_management_screen.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';
import 'package:permission_handler/permission_handler.dart';

const String detectionModelDirectory = 'dummy_models'; // use "models" or "dummy_models"

class HomeWidget extends ConsumerStatefulWidget {
  final CameraDescription camera;
  final String patientId;
  final String patientName;
  final List<String> smearId;

  const HomeWidget({
    super.key,
    required this.camera,
    required this.patientId,
    required this.patientName,
    required this.smearId,
  });

  @override
  ConsumerState<HomeWidget> createState() => _HomeWidgetState();
}

/// Extends [ConsumerState] to integrate with Riverpod for reactive state management.
/// Implements [WidgetsBindingObserver] to listen to app lifecycle events (e.g., resume, pause).
/// Mixes in [CameraLifecycle] to properly handle camera resources across lifecycle changes.
class _HomeWidgetState extends ConsumerState<HomeWidget> with WidgetsBindingObserver, CameraLifecycle {
  final List<XFile> capturedImages = [];
  final List<bool> isProcessing = []; // true = still running // false = done
  final Set<String> cancelled = {}; // paths for deleted images

  final DetectionClassificationIsolateService detectionClassificationIsolateService = DetectionClassificationIsolateService.instance;

  final Map<String, ImageResult> results = {};
  Future<void> pipelineQueue = Future.value(); // Every new task is chained onto this future so tasks run sequentially.
  bool get isAnyProcessing => isProcessing.any((v) => v == true);
  final TextEditingController resolutionController = TextEditingController();

  // parse the input
  double getImageResolution() {
    return double.tryParse(
      resolutionController.text.trim(),
    ) ?? 0.1522;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);  // start observing
    // init model (if not yet ready)
    if (!detectionClassificationIsolateService.isReady) {
      initModel();
    }
    // kick off async setup without awaiting
    _initAsync();
  }

  Future<void> _initAsync() async {
    // request camera permission
    final status = await Permission.camera.request();

    if (!mounted) return; // user may have left

    if (status.isGranted) {
      try {
        // only then init camera
        await initCamera(widget.camera);
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Camera init failed: $e');
        }
      }
    }
  }

  Future<void> initModel() async {
    try {
      await detectionClassificationIsolateService.init(
        detectionModelAssetPath: 'assets/$detectionModelDirectory/detector.pte',
        classificationModelAssetPath: 'assets/$detectionModelDirectory/classifier.pte',
        classificationLabelPath: 'assets/cell_classification_labels.txt',
      );
      ref.read(detectionStatusProvider.notifier).state = 'Capture or choose an image';

    } catch (e) {
      ref.read(detectionStatusProvider.notifier).state = 'Something went wrong. Please restart the app.';
      if (kDebugMode) {
        print('Failed to load model $e');
      }
    }
  }

  Future<void> captureFromCamera() async {
    final capture = await safeCapture();
    if (capture == null) return; // failed or reinit

    await saveAndStartPipeline(
        rawImage: capture,
        capturedImages: capturedImages,
        isProcessing: isProcessing,
        context: context,
        setStateFn: setState,
        detectionClassificationPipeline: enqueuePipeline,
    );
  }

  /// Adds an image to the processing pipeline.
  /// Each call is chained onto [pipelineQueue].
  /// Ensures that images are always processed **one at a time**,
  /// in the order they were enqueued.
  Future<void> enqueuePipeline(XFile img) {
    // Read resolution when image enters the queue
    final imageRes = getImageResolution();
    pipelineQueue = pipelineQueue.then((_) => detectionClassificationPipeline(
      capturedImage: img,
      ref: ref,
      imageRes: imageRes,
      context: context,
      setStateFn: setState,
      capturedImages: capturedImages,
      isProcessing: isProcessing,
      cancelled: cancelled,
      detectionClassificationIsolateService: detectionClassificationIsolateService,
      results: results,
      patientId: widget.patientId,
      patientName: widget.patientName,
      camera: widget.camera,
      ),
    );
    return pipelineQueue;
  }

  /// Tap on camera preview → open gallery and process
  Future<void> pickFromGalleryAndProcess() async {
    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    await processImageFromGallery(
        rawImage: picked,
        setStateFn: setState,
        capturedImages: capturedImages,
        isProcessing: isProcessing,
        detectionClassificationPipeline: enqueuePipeline, // ensure sequential processing
    );
  }

  void cancelAllInFlight() {
    for (int i = 0; i < capturedImages.length; i++) {
      if (isProcessing[i]) {
        cancelled.add(capturedImages[i].path);
      }
    }
  }

  Future<void> safeNavigateForward(WidgetBuilder builder) async {
    // let processing continue in the background
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: builder));
  }

  Future<void> safeReplaceWithPatients() async {
    if (isAnyProcessing) {
      final ok = await confirmAbortDialog(context);
      if (!ok) return;
      cancelAllInFlight();
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => PatientListScreen(camera: widget.camera)),
          (route) => false,
    );
  }

  Future<void> pickZipAndProcess() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );

    if (result == null || result.files.isEmpty) {
      debugPrint('Batch zip: no zip selected');
      return;
    }

    final zipPath = result.files.single.path;
    if (zipPath == null) {
      debugPrint('Batch zip: selected zip has no path');
      return;
    }

    await processImagesFromZip(
      zipPath: zipPath,
      setStateFn: setState,
      capturedImages: capturedImages,
      isProcessing: isProcessing,
      detectionClassificationPipeline: enqueuePipeline,
    );
  }


  @override
  void dispose() {
    disposeCamera();
    resolutionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeController = controller;
    final initFuture = initializeControllerFuture;

    return PopScope(
      canPop: !isAnyProcessing,  // allow normal back only when nothing is processing
      // kick off async flow and return immediately.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return; // already popped by framework

        // run dialog asynchronously
        Future<void>(() async {
          final ok = await confirmAbortDialog(context);
          if (!ok) return;

          cancelAllInFlight(); // make the pipeline bail early

          if (mounted) {
            // explicitly pop after confirmation
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => PatientListScreen(camera: widget.camera)),
                  (route) => false,
            );
          }
        });
      },
    child: Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kAppBar,
        elevation: 0,
        iconTheme: const IconThemeData(color: kTextPrimary),
        title: Text(
          widget.patientName,
          style: GoogleFonts.poppins(
            color: kTextPrimary,
            fontWeight: FontWeight.w600,
            fontSize: Constants.fontSizeM,
          ),
        ),
        centerTitle: true,
        /// nav to all patients
        leading: IconButton(
          tooltip: 'Patients',
          icon: Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: const Icon(
              Icons.people_outline,
              color: kTextPrimary,
            ),
          ),
          onPressed: safeReplaceWithPatients,
        ),
        actions: [
          /// nav to patient results
          IconButton(
            icon: Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: const Icon(
                Icons.data_exploration_outlined,
                size: 22,
              ),
            ),
            onPressed: () {
              safeNavigateForward((_) => CaseManagementScreen(
                camera: widget.camera,
                patientId: widget.patientId,
                patientName: widget.patientName,
                smearId: widget.smearId,
              ));
            },
          ),
        ],
      ),
      body: (safeController == null || initFuture == null)
        ? const Center(
            child: CircularProgressIndicator(color: kAccentSuccess,),
          )
        : CaptureScreenContent(
              controller: safeController,
              initializeControllerFuture: initFuture,
              capturedImages: capturedImages,
              onCapture: captureFromCamera,
              isProcessing: isProcessing,
              onDelete: (index) {
                onDelete(
                  i: index,
                  capturedImages: capturedImages,
                  isProcessing: isProcessing,
                  cancelled: cancelled,
                  ref: ref,
                  setStateFn: setState,
                );
              },
              // onTap: onTileTap,  // feature not needed atm
              onPreviewTap: pickFromGalleryAndProcess,
              isReinitializing: reinitializing,
              patientId: widget.patientId,
              onRetryCamera: () {
                final activeCamera = lastCamera;
                if (activeCamera!= null) {
                  initCamera(activeCamera);
                }
              },
              resolutionController: resolutionController,
              onImportFolder: pickZipAndProcess,
        ),
      ),
    );
  }
}
