import 'package:flutter/material.dart';
import 'cell_lineage.dart';
import 'cell_lineage_mapping.dart';

/// this extension is adding “UI-related behavior” onto the enum itself.
/// it adds extra computed properties to every CellLineage value.
/// since, by default, enum values are just enum values. They do not automatically know things like:
/// how to display themselves nicely, what color should represent them in the UI and so on.
extension CellLineageLabelAndColor on CellLineage {
  String get label => switch (this) {
    CellLineage.granulopoiesis   => 'Granulopoiesis',
    CellLineage.erythropoiesis   => 'Erythropoiesis',
    CellLineage.monopoiesis      => 'Monopoiesis',
    CellLineage.thrombopoiesis => 'Thrombopoiesis',
    CellLineage.lymphopoiesis    => 'Lymphopoiesis',
    CellLineage.other           => 'Other',
  };

  /// Colours matched to the literature chart (design reference image):
  ///   Granulopoiesis   → golden yellow   (myelocyte / band / segmented family)
  ///   Erythropoiesis   → magenta / pink  (erythroblast family)
  ///   Lymphopoiesis    → steel blue      (lymphocyte / plasma family)
  ///   Thrombopoiesis → mid green       (megakaryocyte / platelet family)
  ///   Monopoiesis      → warm brown      (monocyte family)
  ///   Other           → medium grey     (artifacts, unknowns, etc.)
  Color get color => switch (this) {
    CellLineage.granulopoiesis   => const Color(0xFFD4A017), // golden yellow
    CellLineage.erythropoiesis   => const Color(0xFFC2699D), // magenta-pink
    CellLineage.lymphopoiesis    => const Color(0xFF3B7FC4), // steel blue
    CellLineage.monopoiesis      => const Color(0xFF8B5E3C), // warm brown
    CellLineage.thrombopoiesis => const Color(0xFF5A9E3A), // mid green
    CellLineage.other           => const Color(0xFF9E9E9E), // grey
  };
}

// ---------------------------------------------------------------------------
// Per-cell-type colour (used by the bar chart)
// ---------------------------------------------------------------------------

/// Returns a colour for an individual cell type that stays within its
/// lineage hue but is slightly varied so adjacent bars are distinguishable.
Color colorForCellType(String cellType) {
  final lineage = lineageOf(cellType);
  final base = lineage.color;
  final offset = (cellType.hashCode % 5) * 0.04 - 0.08;
  final hsl = HSLColor.fromColor(base);
  final lightness = (hsl.lightness + offset).clamp(0.25, 0.75);
  return hsl.withLightness(lightness).toColor();
}