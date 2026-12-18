import 'package:isar/isar.dart';
import 'package:marrowmind/main.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/patient/domain/patient.dart';
import 'package:marrowmind/modules/results/domain/imported_case.dart';
import 'package:path_provider/path_provider.dart';

/// Checks if patient id of given [ImportedCase] already exists.
Future<bool> isDuplicate(ImportedCase imported) async {
  final existing = await isar.patients
      .filter()
      .patientIdEqualTo(imported.patientId)
      .findFirst();
  return existing != null;
}

/// Persists a given [ImportedCase] to Isar.
Future<void> saveImportedCase(
  ImportedCase imported, {
  required bool existing,
  required bool overwrite,
}) async {
  // persist to Isar
  await isar.writeTxn(() async {
    // If overwriting, delete existing ROIs for this patient
    if (overwrite) {
      await isar.rois.filter().patientIdEqualTo(imported.patientId).deleteAll();
    }

    // If patient doesn't exist, create it
    if (!existing) {
      final now = DateTime.now();
      final patient = Patient(
        patientId: imported.patientId,
        patientName: imported.patientName,
        smearId: [imported.smearId],
        createdAt: now,
      );
      await isar.patients.put(patient);
    }

    // Save ROIs (overwrite or append depending on flag)
    await isar.rois.putAll(imported.rois);
  });
}
