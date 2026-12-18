import 'dart:convert';

import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/reports/utils/effective_classifications_for_reports.dart';
import 'package:marrowmind/modules/results/domain/smear_distribution.dart';

// Counts how many of each FINAL cell type appear across all ROIs for a patient.
// "Final" means: corrected label if available, otherwise original AI label.
SmearDistribution computeSmearDistribution(String patientId, List<Roi> rois) {
  final Map<String, int> allCounts = {}; // e.g. {"other_cell": 3, "myeloblast": 12}
  int totalCells = 0; // total classified cells across all ROIs
  int totalROIs = 0; // total number of image regions processed

  for (final roi in rois) {
    totalROIs++;

    /// Parse original classifications JSON into a flat list of label strings.
    final List<String> classifications = [];
    try {
      final decoded = jsonDecode(roi.classificationsJson);

      if (decoded is List) {
        for (final entry in decoded) {
          if (entry is String) {
            classifications.add(entry);
          }
        }
      } else if (decoded is String) {
        // Sometimes it's a single string rather than a list.
        classifications.add(decoded);
      }
    } catch (_) {}

    /// Parse corrected classifications JSON into a same-length nullable list.
    /// null means "no correction for this cell".
    final List<String?> correctedClassifications = [];

    try {
      final rawCorrectedJson = roi.correctedClassificationsJson;

      if (rawCorrectedJson != null && rawCorrectedJson.trim().isNotEmpty) {
        final decoded = jsonDecode(rawCorrectedJson);

        if (decoded is List) {
          for (final entry in decoded) {
            if (entry is String) {
              correctedClassifications.add(entry);
            } else {
              correctedClassifications.add(null);
            }
          }
        }
      }
    } catch (_) {}

    /// Build the final labels that reports/charts should use.
    final resolvedClassifications = effectiveClassificationsForReports(
      classifications,
      correctedClassifications,
    );

    // Count cells from the resolved list so totals match the chart data.
    totalCells += resolvedClassifications.length;

    // Increment the count for each final cell type label.
    for (final classification in resolvedClassifications) {
      final type = classification.trim().toLowerCase(); // normalize for safety
      allCounts[type] = (allCounts[type] ?? 0) + 1;
    }
  }

  return SmearDistribution(
    patientId,
    totalCells,
    totalROIs,
    allCounts,
  );
}