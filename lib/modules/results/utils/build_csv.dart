import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';

import 'helpers.dart';

Future<File> buildCsv({
  required String patientId,
  required String patientName,
  required List<Roi> rois,
}) async {
  // CSV header
  final rows = <List<String>>[
    [
      'patient_id',
      'image_path',
      'timestamp',
      'detections_json',
      'classifications_json',
      'effectiveClassifications_json'
    ],
  ];

  // add roi rows
  for (final roi in rois) {
    // Decode model predictions from JSON
    final modelClassifications = safeDecodeStringList(roi.classificationsJson);

    // Decode user corrections (nullable slots where no correction was made)
    final correctedClassifications = safeDecodeNullableStringList(
      roi.correctedClassificationsJson,
      fallbackLength: modelClassifications.length,
    );

    // Merge: prefer user correction, fall back to model prediction
    final effectiveClassifications = List<String>.generate(
      modelClassifications.length,
      (i) => correctedClassifications[i] ?? modelClassifications[i],
    );

    rows.add([
      roi.patientId,
      roi.imagePath,
      roi.timeStamp.toIso8601String(),
      roi.detectionsJson,
      roi.classificationsJson,
      jsonEncode(effectiveClassifications),
    ]);
  }

  // convert to CSV string
  final csvData = const ListToCsvConverter(
    fieldDelimiter: ';',
  ).convert(rows);

  // store in temp directory (safe for sharing)
  final dir = await getTemporaryDirectory();

  final safePatient =
      patientName.replaceAll(RegExp(r'[^\w\s-]'), '').replaceAll(' ', '_');

  final fileName =
      'case_${safePatient}_$patientId${DateTime.now().millisecondsSinceEpoch}.csv';

  final file = File('${dir.path}/$fileName');

  // write file
  await file.writeAsString(csvData, flush: true);

  return file;
}
