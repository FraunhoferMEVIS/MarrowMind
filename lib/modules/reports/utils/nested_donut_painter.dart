import 'dart:math';
import 'package:flutter/material.dart';
import 'package:marrowmind/modules/reports/domain/nested_donut_chart_data.dart';
import 'package:marrowmind/modules/reports/utils/cell_lineage_label_and_color.dart';

/// NestedDonutPainter draws a two-ring donut chart:
///   Inner ring → lineage groups (e.g. Granulopoiesis, Erythropoiesis)
///   Outer ring → individual cell types within each group
class NestedDonutPainter extends CustomPainter {
  final List<DonutParentSegment>
      data; // The chart data built by buildNestedDonutData()

  const NestedDonutPainter({
    required this.data,
  });

  /// paint() is called automatically by Flutter whenever the chart needs to be drawn.
  /// [canvas] is the drawing surface; [size] is how much space there is
  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return; // Nothing to draw

    // Add up every cell across all lineage groups to get the grand total.
    // this is needed to calculate what percentage of the circle each slice gets.
    final totalCount = data.fold<int>(
      0,
      (sum, parent) => sum + parent.totalCount,
    );

    if (totalCount == 0) return; // Avoid division by zero

    final center =
        Offset(size.width / 2, size.height / 2); // Middle of the widget
    final outerRadius =
        min(size.width, size.height) / 2; // Largest circle that fits

    // Ring thickness and spacing
    final outerRingWidth = 50.0; // Thickness of the outer (child) ring
    final gapBetweenRings = 10.0; // Empty space between inner and outer rings
    final innerRingWidth = 60.0; // Thickness of the inner (parent) ring

    // Flutter draws arcs along the CENTER line of a stroke, so we offset by half
    // the stroke width to make sure the ring fits within the available radius.
    final outerRect = Rect.fromCircle(
      center: center,
      radius: outerRadius - outerRingWidth / 2, // Center-line of the outer ring
    );

    // Calculate where the inner ring's center-line should sit.
    final innerRadius =
        outerRadius - outerRingWidth - gapBetweenRings - innerRingWidth / 2;

    final innerRect = Rect.fromCircle(
      center: center,
      radius: innerRadius, // Center-line of the inner ring
    );

    // Small gaps (in radians) between slices so they don't visually bleed together.
    const parentGapAngle = 0.018; // Gap between lineage group slices
    const childGapAngle = 0.012; // Gap between individual cell type slices

    // Arcs are drawn clockwise starting from this angle.
    // -pi/2 = the 12 o'clock position (top of the circle).
    double startAngle = -pi / 2;

    for (final parent in data) {
      // How many radians this lineage group occupies on the full circle (2π).
      final rawParentSweep = (parent.totalCount / totalCount) * 2 * pi;
      // Subtract the gap so slices don't touch each other.
      final parentSweep = max(0.0, rawParentSweep - parentGapAngle);

      /// Draw the inner ring arc for this lineage group ---
      final innerPaint = Paint()
        ..color = parent.color
        ..style =
            PaintingStyle.stroke // Stroke = ring shape (not a filled wedge)
        ..strokeWidth = innerRingWidth
        ..strokeCap = StrokeCap.butt; // Flat ends on the arc (no rounded caps)

      canvas.drawArc(
        innerRect,
        startAngle,
        parentSweep,
        false,
        // false = don't draw lines to the center (open arc, not a pie slice)
        innerPaint,
      );

      /// Draw the lineage label + percentage on the inner arc ---
      // Only show the label if the slice is wide enough to fit text (0.45 rad ≈ 26°).
      if (parentSweep > 0.45) {
        final parentPercent = (parent.totalCount / totalCount) * 100;

        _drawArcLabel(
          canvas: canvas,
          center: center,
          radius: innerRadius,
          startAngle: startAngle,
          sweepAngle: parentSweep,
          text: '${parent.lineage.label}\n${parentPercent.toStringAsFixed(1)}%',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
          maxWidth: 90,
        );
      }

      /// Draw the outer ring arcs for each child cell type ---
      // Children start at the same angle as their parent and are drawn side by side.
      double childStartAngle = startAngle;

      for (final child in parent.children) {
        final rawChildSweep = (child.count / totalCount) * 2 * pi;
        final childSweep = max(0.0, rawChildSweep - childGapAngle);

        final childPaint = Paint()
          ..color = child.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = outerRingWidth
          ..strokeCap = StrokeCap.butt;

        canvas.drawArc(
          outerRect,
          childStartAngle,
          childSweep,
          false,
          childPaint,
        );

        /// Draw the cell type label on the outer arc ---
        // Only show the label if the slice is wide enough (0.22 rad ≈ 13°).
        if (childSweep > 0.22) {
          final childPercentWithinLineage =
              (child.count / parent.totalCount) * 100;

          _drawArcLabel(
            canvas: canvas,
            center: center,
            radius: outerRadius - outerRingWidth / 2,
            startAngle: childStartAngle,
            sweepAngle: childSweep,
            text: displayCellClassName(child.cellType),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8,
              fontWeight: FontWeight.w600,
            ),
            maxWidth: 88,
          );
        }

        // Advance the angle by the RAW sweep (not the gap-trimmed one),
        // so gaps stay between slices rather than accumulating as empty space.
        childStartAngle += rawChildSweep;
      }

      startAngle +=
          rawParentSweep; // Move to the start of the next lineage group
    }

    // --- Step 5: Draw the total cell count in the center of the donut ---
    final textPainter = TextPainter(
      text: TextSpan(
        text: '$totalCount\nCells',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(); // layout() calculates the text's width and height

    // Paint the text centered exactly on the canvas center point.
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - textPainter.height / 2,
      ),
    );
  }

  // Draws a text label at the midpoint of an arc.
  // Works by finding the angle halfway through the arc, then using
  // cos/sin to convert that angle into an (x, y) position on the circle.
  void _drawArcLabel({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double startAngle,
    required double sweepAngle,
    required String text,
    required TextStyle style,
    required double maxWidth,
  }) {
    // The angle that points to the middle of this arc slice.
    final midAngle = startAngle + sweepAngle / 2;

    // Convert the angle + radius into an (x, y) point on the canvas.
    // cos() gives the horizontal distance, sin() gives the vertical distance.
    final labelOffset = Offset(
      center.dx + cos(midAngle) * radius,
      center.dy + sin(midAngle) * radius,
    );

    final textPainter = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: maxWidth);

    // Shift left by half the text width and up by half the text height
    // so the text is centered on the label point, not anchored at its top-left.
    textPainter.paint(
      canvas,
      Offset(
        labelOffset.dx - textPainter.width / 2,
        labelOffset.dy - textPainter.height / 2,
      ),
    );
  }

  // Tells Flutter whether to redraw the chart.
  // Returns true only if the data has actually changed, avoiding unnecessary redraws.
  @override
  bool shouldRepaint(covariant NestedDonutPainter oldDelegate) {
    return oldDelegate.data != data;
  }
}

// Converts a snake_case cell type key (e.g. "blast_cell") into a
// human-readable title-case name (e.g. "Blast Cell") for display on the chart.
String displayCellClassName(String key) {
  return key
      .split('_') // ["blast", "cell"]
      .map((word) {
    if (word.isEmpty) return word;
    return word[0].toUpperCase() + word.substring(1); // "Blast", "Cell"
  }).join(' '); // "Blast Cell"
}
