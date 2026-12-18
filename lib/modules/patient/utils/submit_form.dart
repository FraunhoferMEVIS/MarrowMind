import 'dart:convert';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';
import 'package:path/path.dart' as path;
import 'package:flutter/material.dart';
import 'package:marrowmind/main.dart';
import 'package:marrowmind/modules/home/presentation/screens/home_screen.dart';
import 'package:marrowmind/modules/patient/domain/patient.dart';
import 'package:marrowmind/modules/patient/services/access_and_write_to_directory.dart';

void submitForm({
  required BuildContext context,
  required GlobalKey<FormState> formKey,
  required TextEditingController nameController,
  required TextEditingController patientIdController,
  required TextEditingController smearController,
  required CameraDescription camera,
}) async {
  if (!(formKey.currentState?.validate() ?? false)) return;

  final Patient patient = Patient(
    patientName: nameController.text.trim(),
    patientId: patientIdController.text.trim(),
    smearId: [smearController.text.trim()],
    createdAt: DateTime.now(),
  );

  try {
    /// Save to Isar
    await isar.writeTxn(() async {
      await isar.patients.put(patient);
    });
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint('Isar save failed: $e\n$st');
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Error saving to database')),
    );
    return;
  }

  ///get the directory
  Directory dir;
  try {
    // create a safe folder per patient
    dir = await patientFolder(patient);
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint('Creating patient folder failed: $e\n$st');
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Error creating patient folder')),
    );
    return;
  }

  ///write a JSON file into the directory
  try {
    // write JSON file
    final filePath = path.join(dir.path, 'data.json');
    final file = File(filePath);
    await file.writeAsString(jsonEncode(patient.toJson()));
  } catch (e, st) {
    if (kDebugMode) {
      debugPrint('Writing JSON failed: $e\n$st');
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Error saving patient file')),
    );
    return;
  }

  if (!context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Patient registered successfully'),
      backgroundColor: kAccentSuccess,
      duration: const Duration(milliseconds: 1000),
    ),
  );

  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
      builder: (_) => HomeScreen(
        camera: camera,
        patientName: patient.patientName,
        patientId: patient.patientId,
        smearId: patient.smearId,
      ),
    ),
    (route) => false, // remove everything
  );
}
