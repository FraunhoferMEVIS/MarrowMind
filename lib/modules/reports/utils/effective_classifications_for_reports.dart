// For each detected cell, returns whichever label should currently be shown:
// the user's correction if one exists, otherwise the model's original label.
// e.g. model said "lymphocyte" but user changed it to "monocytic_blast" →
// this returns "monocytic_blast" for that cell.
List<String> effectiveClassificationsForReports(
  List<String> classifications, // the original AI-predicted labels, one per cell
  List<String?> correctedClassifications, // user corrections: cell index → new label
) {
  // List.generate creates a new list of the same length as the original
  // For each index i, return the corrected label if one exists, otherwise the original
  return List.generate(classifications.length, (i) {

    // check index is valid before accessing
    if (i < correctedClassifications.length) {

      final corrected = correctedClassifications[i];
      // Use the correction only if it's a real value (not null or blank)
      if (corrected != null && corrected
          .trim()
          .isNotEmpty) {
        return corrected;
      }
    }

    // fall back to original AI prediction
    return classifications[i];
  });
}
