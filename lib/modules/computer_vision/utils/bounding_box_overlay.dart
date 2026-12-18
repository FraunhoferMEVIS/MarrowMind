import 'dart:io';

import 'package:flutter/material.dart';
import 'package:marrowmind/modules/home/domain/bounding_box_painter.dart';
import 'package:marrowmind/modules/home/domain/detected_object.dart';
import 'dart:math' as math;

import 'package:marrowmind/modules/results/utils/interactive_viewer_controller.dart';

class BoundingBoxOverlay extends StatefulWidget {
  final int selectedImageWidth;
  final int selectedImageHeight;
  final File? selectedImage;
  final List<DetectedObject> detectedObjects;
  final DetectedObject? selectedObject;
  final Set<int>? selectedCellTile;
  final InteractiveViewerController interactiveViewerController;

  const BoundingBoxOverlay({
    super.key,
    required this.selectedImageWidth,
    required this.selectedImageHeight,
    required this.selectedImage,
    required this.detectedObjects,
    this.selectedObject,
    this.selectedCellTile,
    required this.interactiveViewerController,
  });

  @override
  State<BoundingBoxOverlay> createState() => _BoundingBoxOverlayState();
}

class _BoundingBoxOverlayState extends State<BoundingBoxOverlay> {
  final TransformationController _transformationController = TransformationController();

  @override
  void initState() {
    super.initState();
    widget.interactiveViewerController.addListener(handleReset);
  }

  @override
  void didUpdateWidget(covariant BoundingBoxOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.interactiveViewerController != widget.interactiveViewerController) {
      oldWidget.interactiveViewerController.removeListener(handleReset);
      widget.interactiveViewerController.addListener(handleReset);
    }
  }

  void handleReset() {
    // resets zoom + pan to the initial state
    _transformationController.value = Matrix4.identity();
  }

  @override
  void dispose() {
    widget.interactiveViewerController.removeListener(handleReset);
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    DetectedObject? scaledSelectedBox;
    List<DetectedObject> scaledSelectedCellTileBoxes = [];

    return LayoutBuilder(
      builder: (context, constraints) {
        // How big the original image can be drawn, preserving aspect ratio
        // Get available drawing area
        final double maxWidth = constraints.maxWidth;
        final double maxHeight = constraints.maxHeight;

        // know the image's intrinsic size
        final double imageWidth = widget.selectedImageWidth.toDouble();
        final double imageHeight = widget.selectedImageHeight.toDouble();

        // compute a uniform scale so the image fits without stretching
        final double scale =
            math.min(maxWidth / imageWidth, maxHeight / imageHeight);
        final double displayWidth = imageWidth * scale; // width actually drawn
        final double displayHeight =
            imageHeight * scale; // height actually drawn

        // Precompute separate X/Y scales for the boxes
        // helps map box coordinates to the drawn image
        final double scaleX = displayWidth / imageWidth;
        final double scaleY = displayHeight / imageHeight;

        /// Transform raw detection coordinates into scaled UI coordinates while tracking selection state.
        final scaledBoxes = widget.detectedObjects.asMap().entries.map((entry) {
            final index = entry.key;
            final obj = entry.value;

            /// Scaled boxes
            // Every x-coordinate must be multiplied by scaleX and every y-coordinate by scaleY
            // to land on the right pixel in the displayed image as the image was resized
            final left = obj.boundingBox.left * scaleX;
            final top = obj.boundingBox.top * scaleY;
            final right = obj.boundingBox.right * scaleX;
            final bottom = obj.boundingBox.bottom * scaleY;
            final scaled = DetectedObject(
              confidence: obj.confidence,
              boundingBox: Rect.fromLTRB(
                // floorToDouble / ceilToDouble snap the coordinates to whole-pixel boundaries
                // builds a crisp, integer-aligned rectangle that safely encloses the scaled detection
                left.floorToDouble(),
                top.floorToDouble(),
                right.ceilToDouble(),
                bottom.ceilToDouble(),
              ),
            );

            // check's if the raw object is the one that the user has currently selected
            if (obj == widget.selectedObject) {
              // takes the newly created scaled object and saves
              // it into scaledSelectedBox
              scaledSelectedBox = scaled;
            }

            // add this scaled box to the collection if its index belongs to the highlighted/expanded group
            if (widget.selectedCellTile?.contains(index) == true) {
              scaledSelectedCellTileBoxes.add(scaled);
            }

            return scaled;
          }).toList();

        return Center(
            child: ClipRect( // keeps zoom/pan from drawing outside the container
              child: InteractiveViewer(
                transformationController: _transformationController,
                panEnabled: true, // allows the user to drag/pan the content with their finger
                scaleEnabled: true, // enables pinch-to-zoom gestures
                minScale: 1.0, // sets the minimum zoom level (1.0 = original size)
                maxScale: 6.0, // sets the maximum zoom level (6.0 = 6x magnification)
                boundaryMargin: const EdgeInsets.all(80), //  Without this, content edges would stick to viewport edges
                child: SizedBox(
                  width: displayWidth,
                  height: displayHeight,
                  child: Stack(
                    children: [
                      // Draw the image with BoxFit.contain (no distortion)
                      Image.file(
                        widget.selectedImage!,
                        width: displayWidth,
                        height: displayHeight,
                        fit: BoxFit.contain,
                      ),

                      // Draw boxes with the exact same scales
                      CustomPaint(
                        // Explicitly passing size again although the constraints for SizedBox exist
                        // Not necessary to be passed but for guarantee
                        size: Size(displayWidth, displayHeight),
                        painter: BoundingBoxPainter(scaledBoxes, scaledSelectedBox, scaledSelectedCellTileBoxes),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
      },
    );
  }
}
