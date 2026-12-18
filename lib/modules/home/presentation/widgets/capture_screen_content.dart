import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/home/presentation/widgets/image_tile.dart';
import 'package:marrowmind/modules/home/utils/providers.dart';
import 'package:marrowmind/modules/home/utils/image_resolution_input.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class CaptureScreenContent extends ConsumerWidget {
  final CameraController controller;
  final Future<void> initializeControllerFuture;
  final List<XFile> capturedImages;
  final VoidCallback onCapture;
  final List<bool> isProcessing;
  final void Function(int index) onDelete;
  final String patientId;

  //final void Function(int index) onTap; // feature not needed atm
  final VoidCallback onPreviewTap;
  final bool isReinitializing;
  final VoidCallback onRetryCamera;
  final TextEditingController resolutionController;
  final VoidCallback onImportFolder;

  const CaptureScreenContent({
    Key? key,
    required this.controller,
    required this.initializeControllerFuture,
    required this.capturedImages,
    required this.onCapture,
    required this.isProcessing,
    required this.onDelete,
    //required this.onTap,
    required this.onPreviewTap,
    required this.isReinitializing,
    required this.patientId,
    required this.onRetryCamera,
    required this.resolutionController,
    required this.onImportFolder,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mediaQuery = MediaQuery.of(context);
    /// subscribe to these providers;
    // ref.watch(...) makes this widget rebuild when the provider value changes.
    final status = ref.watch(detectionStatusProvider);
    final processedImages = ref.watch(processedImagesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
          child: Row(
            children: [
              /// Capture button
              Expanded(
                flex: 3,
                child: ElevatedButton(
                  onPressed: onCapture,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kAccentSuccess,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.camera_alt_outlined,
                      color: kSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              /// Gallery button
              Expanded(
                flex: 1,
                child: ElevatedButton(
                  onPressed: onPreviewTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kAccentSuccess,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: Center(
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: kSurface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // /// zip folder button
              Expanded(
                flex: 1,
                child: Tooltip(
                  message: 'Import Folder',
                  child: ElevatedButton(
                    onPressed: onImportFolder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kAccentSuccess,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Center(
                      child: const Icon(
                        Icons.folder_zip_outlined,
                        color: kSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Secondary classification input
        ImageResolutionInput(
          controller: resolutionController,
        ),

        /// Camera preview
        SizedBox(
          height: mediaQuery.size.height * 0.5,
          width: double.infinity,
          child: Builder(
            builder: (context) {
              // while reinitializing, never try to build the preview
              if (isReinitializing) {
                return const Center(
                    child: CircularProgressIndicator(color: kAccentSuccess),
                );
              }

              // capture the controller instance for this build.
              // prevents referencing a different (possibly disposed) controller if the parent swaps it mid-frame.
              final localController = controller;

              // wait for the controller’s initialization to finish before trying to render a preview
              return FutureBuilder<void>(
                // expose the same init Future the parent created, so UI reflects the real init state
                future: initializeControllerFuture,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Camera failed to start'),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: onRetryCamera, // delegate to parent
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    );
                  }
                  // Not done yet: show safe placeholder
                  final notReady = snap.connectionState != ConnectionState.done;
                  if (notReady || !localController.value.isInitialized) {
                    return Center(
                        child: CircularProgressIndicator(color: kAccentSuccess),
                      );
                  }

                  /// Rebuilds the widget tree whenever the camera controller’s [CameraValue] changes.
                  /// - Registers itself as a listener of [valueListenable].
                  /// - [value] provides the current [CameraValue].
                  /// - [builder] is triggered on every change and should return
                  ///   a widget that reflects the latest camera state.
                  return ValueListenableBuilder<CameraValue>(
                    valueListenable: localController,
                    // listens to the live camera value
                    builder: (context, value, _) {
                      if (!value.isInitialized || value.hasError) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (value.hasError) const Text('Camera error'),
                              ElevatedButton(
                                onPressed: onRetryCamera, // delegate to parent
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                        );
                      }

                      try {
                        final orientation = MediaQuery.of(context).orientation;
                        // value.aspectRatio is width / height from the camera
                        double previewAspectRatio = value.aspectRatio;

                        // If the camera reports a landscape ratio (>1)
                        // but we are in portrait, flip it for correct visual layout
                        // flip: From w/h → h/w
                        //Example: 1.78 (16:9) becomes 1 / 1.78 ≈ 0.56 (9:16)
                        if (orientation == Orientation.portrait && previewAspectRatio > 1.0) {
                          previewAspectRatio = 1 / previewAspectRatio;
                        }
                        return Center(
                          child: AspectRatio(
                            aspectRatio: previewAspectRatio,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child:  CameraPreview(localController),
                            ),
                          ),
                        );

                      } on CameraException {
                        // transient race: fall back to placeholder this frame
                        // this avoids showing an error on the camera preview
                        return const Center(
                          child:
                              CircularProgressIndicator(color: kAccentSuccess),
                        );
                      }
                    },
                  );
                },
              );
            },
          ),
        ),

        const SizedBox(height: 12),

        /// Empty vs. list header
        if (capturedImages.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              status,
              style: GoogleFonts.poppins(
                fontSize: Constants.fontSizeS,
                fontWeight: FontWeight.w600,
                color: kSurface,
              ),
            ),
          )
        else ...[
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(left: 16),
              itemCount: capturedImages.length,
              itemBuilder: (ctx, i) {
                if (isProcessing[i]) {
                  return ImageTile(
                    //onTap: () => onTap(i),
                    imageFile: File(capturedImages[i].path),
                    index: capturedImages.length - i,
                    processing: isProcessing[i],
                    onDelete: () => onDelete(i),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ],
    );
  }
}
