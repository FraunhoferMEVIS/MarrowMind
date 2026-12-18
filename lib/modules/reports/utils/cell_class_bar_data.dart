import 'dart:ui';

import 'package:marrowmind/modules/reports/utils/cell_lineage.dart';

/// Data model for a single bar in the cell classification chart.
/// Holds the cell type label, its count, lineage category, and display color.
class CellClassBarData {
  final String cellType; // e.g. "Blast", "Neutrophil"
  final int count; // raw cell count from the smear
  final CellLineage lineage;
  final Color color; // derived from lineage via cell_lineage_mapping

  CellClassBarData({
    required this.cellType,
    required this.count,
    required this.lineage,
    required this.color,
  });
}
