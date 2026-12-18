// For each detected cell, returns whichever label should currently be shown:
// the user's correction if one exists, otherwise the model's original label.
// e.g. model said "lymphocyte" but user changed it to "monocytic_blast" →
// this returns "monocytic_blast" for that cell.
List<String> effectiveClassifications(
  List<String> classifications, // the original AI-predicted labels, one per cell
  Map<int, String> correctedClassByIndex, // user corrections: cell index → new label
) {
  // List.generate creates a new list of the same length as the original
  return List.generate(
    classifications.length, // how many items to generate (same count as original)
    (i) => correctedClassByIndex[i] ?? classifications[i],
    // correctedClassByIndex[i] looks up whether the user corrected cell at position i.
    // The ?? means "if the left side is null, use the right side instead."
    // So: if a correction exists for index i → use it,
    //     otherwise → fall back to the original AI prediction.
  );
}