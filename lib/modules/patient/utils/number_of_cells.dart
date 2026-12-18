import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/patient/utils/providers.dart';

/// Displays the total number of cells for each patient,
/// calculated as the sum of all cells detected across their ROIs.

/// StreamProvider<int, String> is <ReturnType, ParameterType>
/// (ref, patientId) Function parameters that match those types
/// StreamProvider.family<A, B> is a “function-like provider”
/// it’s literally a provider that takes an argument of type B and produces a value of type A
/// So first type (int) = what the provider returns
/// The second type (String) = the parameter type to pass when you calling it

/// 'family`: keyed by `patientId` so each image has isolated state
/// family makes a parameterized provider:
/// one provider definition that can create many independent instances,
/// each keyed by an argument that is passed, in this case -> patientId
final patientNumberOfCellsStreamProvider = StreamProvider.family<int, String>((ref, patientId) {
  final isar = ref.watch(isarProvider);
  // If patientId is indexed then it is possible to use
  // .where().patientIdEqualTo(patientId)
  final roisQuery = isar.rois
      .filter()
      .patientIdEqualTo(patientId)
      .detectionsJsonIsNotEmpty()
      .build();

  return roisQuery.watch(fireImmediately: true).map((rois) {
    int totalCellsDetections = 0;

    for (final roi in rois) {
      final detections = jsonDecode(roi.detectionsJson) as List;
      totalCellsDetections += detections.length;
    }

    return totalCellsDetections;
  });
});
