import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// A mixin that encapsulates camera lifecycle management.
///
/// - Can only be used by classes that extend [State] of a [StatefulWidget]
///   and implement [WidgetsBindingObserver].
/// - Provides hooks to handle camera initialization, disposal,
///   and responses to app lifecycle changes (e.g., pause, resume).
mixin CameraLifecycle<T extends StatefulWidget> on State<T>, WidgetsBindingObserver {
  CameraController? controller; // nullable // it might not exist yet, and that’s fine.
  Future<void>? initializeControllerFuture;
  bool reinitializing = false; // whether the camera is currently being re-initialized (e.g., after resume).
  bool initInFlight = false; // flag to prevent overlapping initialization calls
  CameraDescription? lastCamera; // cache the last camera used

  /// Initializes the camera with the given [CameraDescription].
  /// - Disposes any previous controller safely.
  /// - Creates a fresh [CameraController] instance.
  /// - Prevents concurrent initialization via [initInFlight].
  Future<void> initCamera(CameraDescription camera) async {
    /// If another initialization is already running, skip this one.
    if (initInFlight) return;
    initInFlight = true;
    reinitializing = true;
    if (mounted) setState(() {}); // trigger a rebuild so the UI can react

    Future<void> doInit() async {
      // dispose old controller if any
      try {
        await controller?.dispose();
      } catch (_) {}

      // always create a fresh controller
      controller = CameraController(
        camera,
        ResolutionPreset.max,
        enableAudio: false,
      );

      // kick off controller initialization.
      // save the Future in a variable in order to await it and expose it to the UI.
      // wrap the init in a timeout to avoid hanging
      final init = controller!.initialize().timeout(const Duration(seconds: 3));

      /// IMPORTANT: publish the init future to the UI before awaiting it,
      initializeControllerFuture = init;
      if (mounted) setState(() {});

      // wait for initialization to complete (or time out with an error)
      await init;
      // configure extras (e.g., flash) after the controller is fully initialized.
      await controller!.setFlashMode(FlashMode.off);
    }

    try {
      lastCamera = camera; // remember it
      try {
        await doInit();
      } on TimeoutException {
        // one retry after a short delay
        await Future.delayed(const Duration(milliseconds: 300));
        await doInit();
      }
    } finally {
      // Reset flags whether successful or failed
      initInFlight = false;
      reinitializing = false;
      if (mounted) setState(() {});
    }
  }

  /// Safely captures an image.
  /// - Awaits initialization if the controller is not ready yet.
  /// - Skips capture if another capture is already in progress.
  /// - If capture fails (e.g., [CameraException]), attempts to
  ///   reinitialize the last known camera before returning null.
  Future<XFile?> safeCapture() async {
    final safeController = controller;
    if (safeController == null) return null;

    final initControllerFuture = initializeControllerFuture;
    if (!safeController.value.isInitialized && initControllerFuture != null) {
      await initControllerFuture;
    }
    if (!safeController.value.isInitialized) return null;
    if (safeController.value.isTakingPicture) return null;
    try {
      return await safeController.takePicture();
    } on CameraException {
      final activeCamera = lastCamera;
      if (activeCamera != null)
      await initCamera(activeCamera);
      return null;
    }
  }

  /// Responds to app lifecycle changes.
  /// - [paused] and [hidden]: dispose of the camera to release resources.
  /// - [resumed]: reinitialize the last used camera on the next frame.
  /// - [inactive] and [detached]: no action needed.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    // if controller isn’t ready yet, ignore
    if (!mounted) return;
    final safeController = controller;

    switch (state) {
      case AppLifecycleState.paused:
        // release the camera when app is not active (Android/Picker/background)
        try {
          await safeController?.dispose();
        } catch (_) {}
        break;

      case AppLifecycleState.hidden:
        setState(() => reinitializing = true); // show spinner immediately
        try {
          await safeController?.dispose();
        } catch (_) {}
        break;

      case AppLifecycleState.resumed:
        setState(() => reinitializing = true);

        final activeCamera = lastCamera;
        if (activeCamera != null) {
          // Schedule a callback to run AFTER the current frame is drawn.
          // this ensures the widget tree has finished building before heavy work.
          // Otherwise, errors may be thrown because the widget tree
          // isn’t ready yet.
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            // This block runs right after the first frame when the app resumes.
            // Good place to safely re-initialize things like the camera.
            if (!mounted) return;
            await initCamera(activeCamera);
          });
        }
        break;

      case AppLifecycleState.inactive:
        //do nothing. Let init/lifecycle settle.
        break;
      case AppLifecycleState.detached:
        // do nothing
        break;
    }
  }

  /// Must be called from the widget’s `dispose` method.
  /// - Removes this object as a [WidgetsBindingObserver].
  /// - Disposes the camera controller.
  @mustCallSuper
  void disposeCamera() {
    WidgetsBinding.instance.removeObserver(this);
    try {
      controller?.dispose();
    } catch (_) {}
  }
}
