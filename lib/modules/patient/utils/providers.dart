import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:marrowmind/main.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/patient/domain/patient.dart';

/// expose the already-open Isar from main.dart
final isarProvider = Provider<Isar>((ref) => isar);

/// Live list of patients (newest first)
final patientsStreamProvider = StreamProvider<List<Patient>>((ref) {
  // use ref.watch so this provider rebuilds if the Isar instance changes
  // (e.g., app restart, user switch), keeping the stream subscription valid
  final isar = ref.watch(isarProvider);
  // watches ALL changes in the patients collection
  return isar.patients.watchLazy(fireImmediately: true).asyncMap((_) {
    return isar.patients.where().sortByCreatedAtDesc().findAll();
  });
});

/// Helper to insert a new patient
// function's type is Future<void> Function(Patient)
// takes a Patient and returns a Future that completes when the insert finishes.
final addPatientProvider = Provider<Future<void> Function(Patient)> ((ref) {
  // grabs the shared Isar instance (no rebuilds needed for writes)
  // so ref.read is appropriate here
  final isar = ref.read(isarProvider);
  // open a write transaction (writeTxn)
  // calls put patients to insert the patient
  // return the Future from writeTxn, callers can await it
  return (patient) => isar.writeTxn(() => isar.patients.put(patient));
});

/// Live list of ROIs for a given patient
/// The query is observed with `.watch(fireImmediately: true)`, so listeners
/// always receive the latest data right away and continue receiving updates
/// whenever the underlying database changes
final patientRoisStreamProvider = StreamProvider.family<List<Roi>, String>((ref, patientId) {
  final isar = ref.watch(isarProvider);
  // If patientId is indexed then it is possible to use
  // .where().patientIdEqualTo(patientId)
  final query = isar.rois
      .filter()
      .patientIdEqualTo(patientId)
      .sortByTimeStampDesc()
      .build();
  return query.watch(fireImmediately: true);
});