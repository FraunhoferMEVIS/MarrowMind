import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/results/utils/parse_corrected_cell_list.dart';

import '../../../main.dart';

/// Fetches saved corrections for an ROI from Isar and returns them as a map.
/// Returns an empty map if no corrections are found (e.g. first time viewing).
/// This function only deals with data — no UI or setState here.
/// The widget calls this and then decides what to do with the result.
Future<Map<int, String>> fetchCorrections(int roiId, int classificationsLength) async {
  // Look up the ROI record in the local Isar database.
  final roi = await isar.rois.get(roiId);
  if (roi == null) return {};

  // Convert the stored JSON string back into a Dart list.
  // e.g. '[null, "monocytic_blast", null]' → [null, "monocytic_blast", null]
  final correctedList = parseCorrectedCellList(
    roi.correctedClassificationsJson,
    classificationsLength,
  );

  /// Converts the full aligned list back into the sparse map format that correctedClassByIndex uses.
  // Build a map of only the corrected cells: index → class key.
  // Skips nulls since null means "no correction made for this cell".
  // e.g. [null, "monocytic_blast", null] → {1: "monocytic_blast"}
  final corrections = <int, String>{};
  for (int i = 0; i < correctedList.length; i++) {
    final v = correctedList[i];
    if (v != null && v.isNotEmpty) corrections[i] = v;
  }

  return corrections;
}