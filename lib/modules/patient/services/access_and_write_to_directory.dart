import 'dart:io';
import 'package:marrowmind/modules/patient/domain/patient.dart';
import 'package:marrowmind/modules/patient/utils/helpers.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

Future<Directory> patientFolder(Patient p) async {
  final base = await getApplicationDocumentsDirectory();
  final dirName = '${p.patientId}_${slugify(p.patientName)}';
  final dir = Directory(path.join(base.path, 'patients', dirName));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir;
}

