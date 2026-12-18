import 'package:marrowmind/modules/reports/utils/cell_lineage.dart';
import 'package:marrowmind/modules/reports/utils/cell_lineage_mapping.dart';

// The six maturity stages of granulopoiesis, ordered from most immature (blast)
// to most mature (segmented). This order controls how the shift chart is displayed.
const granulopoiesisShiftBuckets = [
  'blast',
  'promyelocyte',
  'myelocyte',
  'metamyelocyte',
  'band',
  'segmented',
];

/// Maps each detailed cell class to one of the six maturity buckets above.
/// Multiple specific cell types can share the same bucket — for example,
/// segmented_neutrophil, segmented_eosinophil, and segmented_basophil
/// all count as "segmented" because they are all fully mature granulocytes.
const Map<String, String> granulopoiesisShiftBucketOf = {
  // Early / immature
  'myeloblast': 'blast',
  'myelocytic_blast': 'blast',

  // Promyelocyte
  'promyelocyte': 'promyelocyte',

  // Myelocyte stage
  'neutrophilic_myelocyte': 'myelocyte',
  'eosinophilic_myelocyte': 'myelocyte',
  'immature_basophil': 'myelocyte',

  // Metamyelocyte stage
  'neutrophilic_metamyelocyte': 'metamyelocyte',
  'eosinophilic_metamyelocyte': 'metamyelocyte',

  // Band stage
  'neutrophilic_band': 'band',
  'eosinophilic_band': 'band',

  // Mature segmented stage
  'segmented_neutrophil': 'segmented',
  'segmented_eosinophil': 'segmented',
  'segmented_basophil': 'segmented',

  // Mature reactive state
  'neutrophil_extracellular_trap': 'segmented',
};

/// Groups detailed cell class counts into the six maturity buckets.
/// For example, neutrophilic_band (3) + eosinophilic_band (1) → band: 4.
/// The result always contains all six buckets (defaulting to 0),
/// which ensures the shift chart always renders all stages in the correct order.
Map<String, int> granulopoiesisCounts(Map<String, int> counts) {
  final result = <String, int>{};

  for (final entry in counts.entries) {
    final cellType = entry.key;
    final count = entry.value;

    // Keep only cell classes that belong to the granulopoiesis lineage.
    if (lineageOf(cellType) == CellLineage.granulopoiesis) {
      result[cellType] = count;
    }
  }

  return result;
}

/// Converts raw bucket counts into percentages relative to all granulopoiesis cells.
/// For example, if 30 out of 100 granulopoiesis cells are in "segmented" → 30.0%.
/// This is what the maturation shift chart actually plots on its Y-axis.
Map<String, int> buildGranulopoiesisShiftBucketCounts(Map<String, int> counts) {
  // Start every maturity bucket at 0 so the final chart always has a stable order.
  final bucketCounts = <String, int>{
    for (final bucket in granulopoiesisShiftBuckets) bucket: 0,
  };

  for (final entry in counts.entries) {
    final cellType = entry.key;
    final count = entry.value;

    // Look up which maturity bucket this detailed cell class belongs to.
    final bucket = granulopoiesisShiftBucketOf[cellType];

    // Skip anything that does not belong to the granulopoiesis shift model.
    if (bucket == null) continue;

    // Add this cell class count into its maturity bucket.
    bucketCounts[bucket] = (bucketCounts[bucket] ?? 0) + count;
  }

  return bucketCounts;
}

Map<String, double> buildGranulopoiesisShiftPercentages(
    Map<String, int> bucketCounts) {
  // Total number of granulopoiesis cells across all maturity buckets.
  final total = bucketCounts.values.fold<int>(
    0,
    (sum, value) => sum + value,
  );

  // If there are no granulopoiesis cells, return 0% for every bucket.
  if (total == 0) {
    return {
      for (final bucket in granulopoiesisShiftBuckets) bucket: 0,
    };
  }

  // Convert each bucket count into a percentage of total granulopoiesis.
  return {
    for (final bucket in granulopoiesisShiftBuckets)
      bucket: ((bucketCounts[bucket] ?? 0) / total) * 100,
  };
}
