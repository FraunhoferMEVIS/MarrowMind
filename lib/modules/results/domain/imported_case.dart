import 'dart:io';

import 'package:marrowmind/modules/home/domain/roi.dart';

class ImportedCase {
  final String patientId;
  final String patientName;
  final String smearId;
  final List<Roi> rois;
  final Directory extractedDir;

  ImportedCase({
    required this.patientId,
    required this.patientName,
    required this.smearId,
    required this.rois,
    required this.extractedDir,
  });
}
