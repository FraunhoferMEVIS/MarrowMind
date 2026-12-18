import 'package:flutter/material.dart';
import 'package:marrowmind/modules/reports/utils/cell_lineage.dart';

// Represents one slice of the inner donut ring.
// Each slice = one specific cell type (e.g. "Blast", "Neutrophil").
class DonutChildSegment {
  final String cellType; // Name of the cell type
  final int count;       // How many of this cell were found
  final Color color;     // Color used to draw this slice

  const DonutChildSegment({
    required this.cellType,
    required this.count,
    required this.color,
  });
}

// Represents one slice of the outer donut ring.
// Each slice = one cell lineage group
// It holds the combined count of all its child cell types.
class DonutParentSegment {
  final CellLineage lineage;            // Which lineage group this slice belongs to
  final int totalCount;                 // Total cells across all children in this group
  final Color color;                    // Color used to draw this slice
  final List<DonutChildSegment> children; // The individual cell types that make up this group

  const DonutParentSegment({
    required this.lineage,
    required this.totalCount,
    required this.color,
    required this.children,
  });
}