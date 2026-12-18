import 'package:flutter/material.dart';
import 'package:marrowmind/modules/home/domain/detected_object.dart';

/// Custom painter to draw just bounding boxes on a canvas.
class BoundingBoxPainter extends CustomPainter {
  /// list of boxes to render
  final List<DetectedObject> boxes;
  final DetectedObject? selectedBox;
  final List<DetectedObject> scaledSelectedCellTileBoxes;

  BoundingBoxPainter(this.boxes, this.selectedBox, this.scaledSelectedCellTileBoxes);

  @override
  void paint(Canvas canvas, Size size) {
    /// draw all standard boxes (teal)
    for (var b in boxes) {
      drawBox(canvas, b.boundingBox, Colors.teal.shade400, 0.8);
    }

    /// draw the highlighted group (orange)
    if (scaledSelectedCellTileBoxes.isNotEmpty) {
      for (var b in scaledSelectedCellTileBoxes) {
        drawBox(canvas, b.boundingBox, Colors.orange, 0.8);
      }
    }

    /// draw the single selected box (yellow)
    if (selectedBox != null) {
      drawBox(canvas, selectedBox!.boundingBox, Colors.yellow, 1.2);
    }
  }

  /// Helper method to keep code DRY (Don't Repeat Yourself)
  void drawBox(Canvas canvas, Rect rect, Color color, double strokeWidth) {
    // Paint for the bounding box border (stroke)
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(2)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant BoundingBoxPainter oldDelegate) {
    return oldDelegate.boxes != boxes ||
        oldDelegate.selectedBox != selectedBox ||
        oldDelegate.scaledSelectedCellTileBoxes != scaledSelectedCellTileBoxes;
  }
}
