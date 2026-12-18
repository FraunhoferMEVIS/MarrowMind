import 'dart:convert';

/// Parses a JSON string into a fixed-length list of nullable strings.
///
/// Used to deserialize corrected cell label data from storage, where each
/// index corresponds to a detected cell and the value is the corrected
/// classification label (or null if no correction was made).
///
/// [jsonStr]     - A JSON-encoded list string (e.g. '["artifact", null, "myeloblast"]').
///                 If null or empty, returns a null-filled list of [expectedLength].
/// [expectedLength] - The required length of the returned list, matching the
///                    number of detected cells in the current image.
///
/// Returns a [List<String?>] of exactly [expectedLength] elements.
List<String?> parseCorrectedCellList(String? jsonStr, int expectedLength) {
  if (jsonStr == null || jsonStr.isEmpty) {
    return List<String?>.filled(expectedLength, null);
  }

  final decodedList = (jsonDecode(jsonStr) as List);

  // Guard against length mismatch: if stored corrections don't line up with
  // current detections, only fill the indices that exist in both.
  final correctedLabels = List<String?>.filled(expectedLength, null);

  for (int i = 0; i < correctedLabels.length && i < decodedList.length; i++) {
    final rawValue = decodedList[i];
    // JSON nulls stay null; everything else is coerced to a string.
    correctedLabels[i] = (rawValue == null) ? null : rawValue.toString();
  }

  return correctedLabels;
}