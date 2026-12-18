import 'package:flutter/material.dart';
import 'package:marrowmind/modules/reports/domain/nested_donut_chart_data.dart';
import 'package:marrowmind/modules/reports/utils/cell_lineage.dart';
import 'package:marrowmind/modules/reports/utils/cell_lineage_mapping.dart';
import 'package:marrowmind/modules/reports/utils/cell_lineage_label_and_color.dart';

// Converts a flat map of { cellType → count } into the nested structure
// the donut chart needs: parent lineage groups, each containing their child cell types.
List<DonutParentSegment> buildNestedDonutData(Map<String, int> counts) {
  /// The donut chart only shows these two lineage groups — all others are ignored
  const allowedLineages = {
    CellLineage.granulopoiesis,
    CellLineage.erythropoiesis,
  };

  // This will hold each lineage mapped to its list of child segments.
  // e.g. { granulopoiesis: [myeloblast, myelocytic_blast, ...], ... }
  final Map<CellLineage, List<DonutChildSegment>> grouped = {};

  for (final entry in counts.entries) {
    final cellType = entry.key;
    final count = entry.value;

    // Look up which lineage group this cell type belongs to.
    final lineage = lineageOf(cellType);

    // Skip cell types that don't belong to our two allowed lineages.
    if (!allowedLineages.contains(lineage)) continue;

    // Create an empty list for this lineage if we haven't seen it yet.
    grouped.putIfAbsent(lineage, () => []);

    // Add this cell type as a child segment (using the lineage's base color for now).
    grouped[lineage]!.add(
      DonutChildSegment(
        cellType: cellType,
        count: count,
        color: lineage.color, // Placeholder — shade variants are applied below.
      ),
    );
  }

  // Turn each lineage group into a DonutParentSegment.
  final parents = grouped.entries.map((entry) {
    final lineage = entry.key;
    final rawChildren = entry.value;

    // Put the most common cell types first within this lineage group.
    rawChildren.sort((a, b) => b.count.compareTo(a.count));

    // Rebuild the children list, this time with proper shade variants per child.
    final children = List.generate(rawChildren.length, (index) {
      final child = rawChildren[index];

      return DonutChildSegment(
        cellType: child.cellType,
        count: child.count,
        // Give each child a slightly different shade so they look distinct on the chart.
        color: childShadeVariant(
          lineage.color, // Base color of the parent lineage
          index,         // Position of this child in the sorted list
          rawChildren.length, // Total children — needed to spread shades evenly
        ),
      );
    });

    // Sum up all child counts to get the total for this parent segment.
    final totalCount = children.fold<int>(
      0,
          (sum, child) => sum + child.count,
    );

    return DonutParentSegment(
      lineage: lineage,
      totalCount: totalCount,
      color: lineage.color,
      children: children,
    );
  }).toList();

  // Put the larger lineage group first so the chart looks consistent.
  parents.sort((a, b) => b.totalCount.compareTo(a.totalCount));

  return parents;
}

// Returns a lightness-shifted shade of [base] for a child segment.
// Children in the middle of the list get the base lightness;
// those near the start get slightly lighter, those near the end slightly darker
// (or vice versa), so each slice on the inner ring is visually distinct.
Color childShadeVariant(Color base, int index, int totalChildren) {
  // Convert the color to HSL so we can adjust lightness easily.
  final hsl = HSLColor.fromColor(base);

  // Edge case: only one child — just nudge it a bit lighter so it doesn't
  // look identical to the parent ring and return early.
  if (totalChildren <= 1) {
    return hsl.withLightness(
      (hsl.lightness + 0.08).clamp(0.25, 0.80), // clamp keeps it in a visible range
    ).toColor();
  }

  // Find the middle index so shades spread symmetrically around the base color.
  // e.g. for 5 children: center = 2.0, so index 0 gets -0.16, index 4 gets +0.16
  final center = (totalChildren - 1) / 2.0;
  final offset = (index - center) * 0.08; // 0.08 = lightness step per position

  // Apply the offset and clamp to [0.25, 0.80] to avoid near-black or near-white.
  final adjustedLightness = (hsl.lightness + offset).clamp(0.25, 0.80);

  return hsl.withLightness(adjustedLightness).toColor();
}