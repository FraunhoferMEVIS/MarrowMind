import 'package:isar/isar.dart';

part 'roi.g.dart';

@collection
class Roi {
  Id id = Isar.autoIncrement; // required to uniquely identify objects in Isar
  late String patientId;
  late String imagePath;
  late DateTime timeStamp;
  late String detectionsJson;
  late String classificationsJson;
  /// Stores user corrections as a JSON array, one entry per detected cell.
  /// Each entry is either a class key string (if the user changed that cell's label)
  /// or null (if the model's original label was kept).
  /// Example of what is actually stored (JSON array): '[null, "monocytic_blast", null, "lymphocyte", null]'
  /// Example after decoding the JSON array: [null, "monocytic_blast", null, "lymphocyte", null]
  String? correctedClassificationsJson;

  Roi({
    required this.imagePath,
    required this.patientId,
    required this.timeStamp,
    required this.detectionsJson,
    required this.classificationsJson,
    this.correctedClassificationsJson,
  });
}
