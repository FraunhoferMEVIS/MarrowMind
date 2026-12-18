import 'package:flutter/material.dart';

void generatePatientId({
  required TextEditingController nameController,
  required TextEditingController patientIdController,
}) {
  final name = nameController.text.trim();

  if (name.isEmpty) {
    patientIdController.clear();
    return;
  }

  final parts = name.split(RegExp(r'\s+'));
  final firstInitial = parts.first[0].toUpperCase();
  final lastInitial = parts.length > 1 ? parts.last[0].toUpperCase() : 'X';

  final uniquePart = DateTime.now().millisecondsSinceEpoch;

  final nextId = 'P-$firstInitial$lastInitial-$uniquePart';

  patientIdController.text = nextId;
}