import 'dart:convert';
import 'package:isar/isar.dart';
import 'package:marrowmind/main.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';

/// Save a capture using already-serialized data.
Future<Id> saveCaptureToIsar({
  required String imagePath,
  required String patientId,
  required List<Map<String, dynamic>> detections,
  required List<String> classifications,
  DateTime? timestamp,
}) async {
  final capture = Roi(
    imagePath: imagePath,
    patientId: patientId,
    timeStamp: timestamp ?? DateTime.now(),
    detectionsJson: jsonEncode(detections),
    classificationsJson: jsonEncode(classifications),
    /// initializing correctedClassificationsJson with a null-filled JSON array
    /// with the same length as the classifications
    /// '[null, null, null, null, null]'
    /// implying no corrections yet
    correctedClassificationsJson: jsonEncode(
      List<String?>.filled(classifications.length, null),
    ),
  );

  return await isar.writeTxn(() async => await isar.rois.put(capture));
}
