import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/results/domain/imported_case.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

// This function consumes a .marrowmind ZIP archive with the structure:
// .marrowmind (ZIP)
// ├── manifest.json
// └── images/
//     ├── <uuid>.jpg
//     └── ...
//
// The goal is to extract contents to a temp directory, parse the manifest,
// and reconstruct domain objects (`Cell` and `ImportedCase`).
Future<ImportedCase> importCase(String marrowmindPath) async {
  // PathProvider MUST run on the main isolate (plugin).
  final documentsDir = await getApplicationDocumentsDirectory();

  // run heavy work in a background isolate
  // compute<T, R>(callback, message)
  // - T = type of the single input argument sent to the isolate
  // - R = type of the value returned from the isolate
  // compute only sends ONE argument, so multiple values are packed into a Map.
  final raw = await compute<Map<String, String>, Map<String, dynamic>>(
    // pass multiple values to the function's param
    _importCaseIsolateEntry,
    {
      'marrowmindPath': marrowmindPath,
      'importsRootPath': documentsDir.path,
    },
  );

  // back on the main isolate: rebuild domain objects.
  final extractedDir = Directory(raw['extractedDirPath'] as String);

  final rois = (raw['rois'] as List)
      .cast<Map<String, dynamic>>()
      .map(
        (m) {
          final capturedAt = m['capturedAt'] as String? ?? '';
          final parsed = DateTime.tryParse(capturedAt);
          if (parsed == null && kDebugMode) {
            debugPrint('Malformed capturedAt timestamp "$capturedAt" '
                'for image ${m['imagePath']}; falling back to now.');
          }
          return Roi(
            imagePath: m['imagePath'] as String,
            patientId: m['patientId'] as String,
            timeStamp: parsed ?? DateTime.now(),
            detectionsJson: m['detectionsJson'] as String,
            classificationsJson: m['classificationsJson'] as String,
            correctedClassificationsJson: m['correctedClassificationsJson'] as String?,
          );
        },
      )
      .toList();

  return ImportedCase(
    patientId: raw['patientId'] as String,
    patientName: raw['patientName'] as String,
    smearId: raw['smearId'] as String,
    rois: rois,
    extractedDir: extractedDir,
  );
}

/// This function runs entirely in the background isolate.
/// IMPORTANT:
/// - It receives exactly ONE argument (a Map bundled with all needed values).
/// - It must return a value that can be sent across isolates (Map, List, String, etc.).
/// - No plugins or BuildContext allowed here—pure Dart & filesystem only.
Map<String, dynamic> _importCaseIsolateEntry(Map<String, String> args) {
  // extract values from the single Map argument.
  // even though it feels like multiple params,
  // the isolate only receives ONE argument, so it needs to unpacked manually.
  final marrowmindPath = args['marrowmindPath']!;
  final importsRootPath = args['importsRootPath']!;

  // read archive
  final zipBytes = File(marrowmindPath).readAsBytesSync();
  // decode archive in memory
  final archive = ZipDecoder().decodeBytes(zipBytes);

  // Ensure the permanent imports folder exists.
  // Its path is provided by the main isolate.
  final importsRoot = Directory(importsRootPath);
  importsRoot.createSync(recursive: true);

  // Create a separate folder for this import with an automatically
  // generated unique suffix after 'mm_import_'.
  // The folder lives under importsRoot, not in the temporary cache.
  final extractDir = importsRoot.createTempSync('mm_import_');

  try {
    File? manifestFile;
    // Use a map to quickly look up extracted images by their relative path
    final imageFiles = <String, File>{};

    for (final file in archive) {
      final outPath = p.join(extractDir.path, file.name);

      if (file.isFile) {
        // Use `..createSync` for a concise, efficient way to create the file
        // and necessary parent directories.
        final outFile = File(outPath)..createSync(recursive: true);
        outFile.writeAsBytesSync(file.content as List<int>);

        if (p.basename(file.name) == 'manifest.json') {
          manifestFile = outFile;
        } else if (file.name.toLowerCase().startsWith('images/')) {
          // ZIPs use forward slashes (/) for paths, even on Windows.
          imageFiles[file.name.replaceAll('\\', '/')] = outFile;
        }
      } else {
        // create directories (recursively is handled by `createSync` on the file above,
        // but explicitly creating directories ensures empty folders are preserved).
        Directory(outPath).createSync(recursive: true);
      }
    }

    if (manifestFile == null) {
      throw Exception('manifest.json missing');
    }

    // Parse manifest
    final manifest = jsonDecode(
      manifestFile.readAsStringSync(),
    ) as Map<String, dynamic>;

    // reconstruct domain objects
    final patientId =
        manifest['patientId'] as String; // extract required top-level fields.
    final patientName = manifest['patientName'] as String;

    // smearId: List<String> in JSON
    final rawSmear = manifest['smearId'] as List? ?? const [];
    final smearIdsList = List<String>.from(rawSmear);
    final smearId = smearIdsList.isNotEmpty ? smearIdsList.first : '';

    final items = (manifest['items'] as List).cast<
        Map<String,
            dynamic>>(); // .cast to ensure type safety when iterating over the list.

    final rawRois = <Map<String, dynamic>>[];

    for (final item in items) {
      final relImage = item['image'] as String;
      final extractedImage = imageFiles[
          relImage]; // look up the extracted file using the relative path key
      if (extractedImage == null) continue;

      final corrected = item['correctedClassifications']; // may be null
      final correctedList = (corrected is List) ? corrected : null;

      // Construct the ROI object using extracted data.
      rawRois.add({
        'imagePath': extractedImage.path,
        'patientId': patientId,
        'capturedAt': item['capturedAt'] as String? ?? '',
        // Pre-encode to JSON here so the main isolate doesn’t have to.
        'detectionsJson': jsonEncode(item['detections'] ?? []),
        'classificationsJson': jsonEncode(item['classifications'] ?? []),
        'correctedClassificationsJson': jsonEncode(
          correctedList ??
              List<dynamic>.filled(
                ((item['classifications'] as List?) ?? const []).length,
                null,
              ),
        ),
      });
    }

    // Return plain data (Map + List + primitives) — safe to send between isolates.
    return {
      'patientId': patientId,
      'patientName': patientName,
      'smearId': smearId,
      'extractedDirPath': extractDir.path,
      'rois': rawRois,
    };
  } catch (e) {
    try {
      extractDir.deleteSync(recursive: true);
    } catch (_) {
      // best-effort cleanup; ignore failures here
    }
    rethrow;
  }
}
