import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/patient/domain/patient.dart';
import 'package:marrowmind/modules/patient/utils/providers.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

Future<void> deletePatient(
    BuildContext context, WidgetRef ref, Patient patient) async {
  // capture a stable messenger before awaits
  final messenger = ScaffoldMessenger.of(context);

  /// showDialog	is a Function	- Displays a modal dialog and returns a Future<T?>
  /// AlertDialog	is a Widget	- The visual dialog shown inside showDialog
  /// await showDialog<bool> is an Expression - Waits for user action (e.g., true or false)
  /// .pop(value) is a Method - Closes the dialog and passes value back
  final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Delete patient?'),
          content: Text('Are you sure you want to delete this patient?\n'
              'This will remove "${patient.patientName}" permanently.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ) ??
      false;

  if (!confirmed) return;

  final isar = ref.read(isarProvider);
  await isar.writeTxn(() async {
    await isar.rois.filter().patientIdEqualTo(patient.patientId).deleteAll(); // delete associated rois
    await isar.patients.delete(patient.id); // delete the patient
  });

  messenger.showSnackBar(
    SnackBar(
      content: Text('Deleted ${patient.patientName}'),
      duration: Duration(milliseconds: 3000),
      backgroundColor: kError,
    ),
  );
}
