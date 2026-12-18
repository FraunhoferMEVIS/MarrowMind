import 'dart:convert';

import 'package:marrowmind/main.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';

/// Saves the user's corrections to the database so they persist after the app closes.
/// Converts the sparse map back into a full aligned list before saving.
/// e.g. {1: "monocytic_blast"} → '[null, "monocytic_blast", null, null, null]'
Future<void> persistCorrections({
  required int isarCellId,
  required List<String> classifications,
  required Map<int, String> correctedClassByIndex,
}) async {

  final roiId = isarCellId;

  final len = classifications.length;

  // Start with a null-filled list (one slot per detected cell).
  // Then fill in only the corrected ones by their index.
  // This keeps the list aligned with the detections array.
  // e.g. {1: "monocytic_blast", 3: "lymphocyte"} → [null, "monocytic_blast", null, "lymphocyte", null]
  final corrected = List<String?>.filled(len, null);
  correctedClassByIndex.forEach((idx, key) {
    if (idx >= 0 && idx < len) corrected[idx] = key;
  });

  // Open a write transaction and update the cell record in Isar.
  await isar.writeTxn(() async {
    final roi = await isar.rois.get(roiId);

    // ROI was deleted while working — nothing to update.
    if (roi == null) return;

    // Encode the list as a JSON string and save it.
    // e.g. [null, "monocytic_blast", null] → '[null, "monocytic_blast", null]'
    roi.correctedClassificationsJson = jsonEncode(corrected);
    await isar.rois.put(roi);
  });
}
