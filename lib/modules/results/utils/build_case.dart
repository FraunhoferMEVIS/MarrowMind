import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

Future<File> buildCase({
  required String patientId,
  required String patientName,
  required List<String> smearId,
  required List<Roi> rois,
}) async {
  // 1. Setup Temporary Directories
  // working dir in temp (zip its contents)
  final tmp = await getTemporaryDirectory();
  // Using ISO8601 string, sanitized for file system compatibility.
  // It always uses the Year-Month-Day structure: YYYY-MM-DD. e.g. 2025-11-25T14:30:15
  final timeStamp = DateTime.now().toIso8601String().replaceAll(':', '-');
  final workDir = Directory(p.join(tmp.path, 'mm_export_$timeStamp'));
  final imagesDir = Directory(p.join(workDir.path, 'images'));
  // Use `recursive: true` to ensure all parent directories exist
  await imagesDir.create(recursive: true);

  // 2. Process ROIs: Copy Images & Build Manifest Items
  // copy images → images/ and build manifest.items
  final items = <Map<String, dynamic>>[];
  // Re-use a single Uuid generator instance for efficiency
  final uuid = const Uuid();

  for (final roi in rois) {
    // the original captured image inside the app
    final src = File(roi.imagePath);
    // CRITICAL CHECK: Always validate source file existence before processing
    // use continue within loops
    if (!await src.exists()) continue;

    final id = uuid.v4();
    final ext = p.extension(src.path).toLowerCase().isEmpty
        ? '.jpg'
        : p.extension(src.path).toLowerCase();
    // where this image will live inside the export folder
    final relativePath = p.join('images', '$id$ext');
    final destinationFile = File(p.join(workDir.path, relativePath));

    // Copy image bytes from original path → export folder.
    // Best Practice: Use Stream copy for large files to avoid memory spikes.
    await src.openRead().pipe(destinationFile.openWrite());

    // Build the manifest item entry
    items.add({
      'id': id,
      // Manifest paths must use forward slashes ('/') for
      // cross-platform archive compatibility (even on Windows)
      'image': relativePath.replaceAll('\\', '/'),
      'capturedAt': roi.timeStamp.toUtc().toIso8601String(),
      // Safely parse JSON strings from the database fields
      'detections': safeDecodeList(roi.detectionsJson),
      'classifications': safeDecodeList(roi.classificationsJson),
      'correctedClassifications': safeDecodeNullableStringList(
        roi.correctedClassificationsJson,
        fallbackLength: (safeDecodeList(roi.classificationsJson)).length,
      ),
    });
  }

  // 3. Write Main Manifest File
  final manifest = {
    // Define the schema version for backward/forward compatibility checks
    // on import/consumption
    'schemaVersion': 1,
    'exportedAt': DateTime.now().toUtc().toIso8601String(),
    'patientId': patientId,
    'patientName': patientName,
    'smearId': smearId,
    'regions': items.length, // 1 “region” per roi record you saved
    'items': items,
  };
  // Creates a reference to the 'manifest.json' file inside the project's work directory.
  final manifestFile = File(p.join(workDir.path, 'manifest.json'));
  // Takes the manifest data, turns it into a neatly formatted JSON string,
  // and then asynchronously writes that string to the file referenced by manifestFile
  await manifestFile.writeAsString(const JsonEncoder.withIndent('  ').convert(manifest));

  // create the .marrowmind (zip) beside temp
  final safePatientId =
      patientId.replaceAll(RegExp(r'[^\w\s-]'), '').replaceAll(' ', '_');
  final outputFile = File(p.join(tmp.path, 'case_${safePatientId}_$timeStamp.marrowmind'));
  // specialized tool (encoder) whose only job is to efficiently
  // collect a list of files and folders and compress them into a single .zip file
  final encoder = ZipFileEncoder();
  // starts the creation of the physical ZIP archive at the specified path.
  encoder.create(outputFile.path);
  // Add the contents of workDir (no nesting folder)
  // `includeDirName: false` is crucial to ensure manifest.json and images/
  // are at the ZIP root, which is the expected archive structure.
  encoder.addDirectory(workDir, includeDirName: false);
  encoder.close();

  // cleanup the working folder
  try {
    await workDir.delete(recursive: true);
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Failed to clean up workDir $workDir: $e');
    }
  }

  return outputFile;
}

// classificationsJson is a JSON-encoded *string array* in the DB.
// detectionsJson is a JSON-encoded *object array*.
// This helper safely parses either; if parsing fails, return empty list.
List<dynamic> safeDecodeList(String jsonStr) {
  try {
    final v = jsonDecode(jsonStr);
    return (v is List) ? v : const [];
  } catch (_) {
    return const [];
  }
}

/// This guarantees:
// export always contains correctedClassifications of correct length
// even if older DB rows had it as null
List<dynamic> safeDecodeNullableStringList(String? jsonStr, {required int fallbackLength}) {
  if (jsonStr == null || jsonStr.isEmpty) {
    return List<dynamic>.filled(fallbackLength, null);
  }
  try {
    final v = jsonDecode(jsonStr);
    if (v is List) return v;
  } catch (_) {}
  return List<dynamic>.filled(fallbackLength, null);
}
