import 'package:flutter/material.dart';
import 'package:marrowmind/modules/reports/domain/nested_donut_chart_data.dart';
import 'package:marrowmind/modules/reports/utils/build_nested_donut_data.dart';
import 'package:marrowmind/modules/reports/utils/cell_lineage_label_and_color.dart';
import 'package:marrowmind/modules/reports/utils/nested_donut_painter.dart';
import 'package:marrowmind/modules/results/domain/smear_distribution.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

// Builds the full donut chart section: the chart itself + a legend below it.
// [smear] contains the raw cell counts from the smear analysis.
Widget buildNestedDonutChart(SmearDistribution smear) {
  // Convert the flat { cellType → count } map into the nested segment structure
  // that the painter and legend both need.
  final donutData = buildNestedDonutData(smear.cellCounts);

  // Sum all parent totals to get the overall cell count for percentage calculations.
  final totalCount = donutData.fold<int>(
    0,
        (sum, parent) => sum + parent.totalCount,
  );

  // If there are no relevant cells at all, show a plain message instead of an empty chart.
  if (donutData.isEmpty || totalCount == 0) {
    return const Text(
      'No granulopoiesis or erythropoesis data available.',
      style: TextStyle(color: kSurface),
    );
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Section title
      const Text(
        'Granulopoiesis & Erythropoesis Distribution',
        style: TextStyle(
          color: kSurface,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 16),

      // The donut chart itself, drawn inside a fixed 340×340 box.
      // CustomPaint hands the canvas over to NestedDonutPainter, which does all the drawing.
      Center(
        child: SizedBox(
          width: 340,
          height: 340,
          child: CustomPaint(
            painter: NestedDonutPainter(data: donutData),
          ),
        ),
      ),

      const SizedBox(height: 20),

      // Legend — one _LineageLegendSection per lineage group, listed below the chart.
      // The '...' (spread operator) flattens the list of widgets into the Column's children.
      ...donutData.map((parent) {
        final parentPercent = (parent.totalCount / totalCount) * 100;

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _LineageLegendSection(
            parent: parent,
            totalCount: totalCount,
            parentPercent: parentPercent,
          ),
        );
      }),
    ],
  );
}

/// Displays one lineage group in the legend:
//   • A colored square + the group name, count, and percentage (bold header row)
//   • An indented list of child cell types below it, each with their own color square
class _LineageLegendSection extends StatelessWidget {
  final DonutParentSegment parent;  // The lineage group to display
  final int totalCount;             // Grand total cells (for child percentage calc)
  final double parentPercent;       // Pre-calculated percentage for this group

  const _LineageLegendSection({
    required this.parent,
    required this.totalCount,
    required this.parentPercent,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- Lineage group header row ---
        Row(
          children: [
            // Small colored square matching the inner ring color for this lineage
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: parent.color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${parent.lineage.label} — ${parent.totalCount} '
                    '(${parentPercent.toStringAsFixed(1)}%)',
                style: const TextStyle(
                  color: kSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // --- Child cell type rows, indented under their parent ---
        ...parent.children.map((child) {
          final childPercent = (child.count / totalCount) * 100;

          return Padding(
            padding: const EdgeInsets.only(left: 22, bottom: 4), // indent = 22px
            child: Row(
              children: [
                // Smaller square using the child's shade variant color
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: child.color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${displayCellClassName(child.cellType)} — ${child.count} '
                        '(${childPercent.toStringAsFixed(1)}%)',
                    style: const TextStyle(
                      color: kSurface,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

// Converts a snake_case key (e.g. "blast_cell") into a readable name ("Blast Cell").
// Duplicated here from nested_donut_painter.dart so this file stays self-contained.
String displayCellClassName(String key) {
  return key
      .split('_')              // ["blast", "cell"]
      .map((word) {
    if (word.isEmpty) return word;
    return word[0].toUpperCase() + word.substring(1); // "Blast", "Cell"
  })
      .join(' ');              // "Blast Cell"
}