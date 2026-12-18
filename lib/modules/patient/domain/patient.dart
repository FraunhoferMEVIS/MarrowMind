import 'package:isar/isar.dart';
import 'package:json_annotation/json_annotation.dart';

part 'patient.g.dart';

@JsonSerializable()

@collection
class Patient {
  Id id = Isar.autoIncrement; // required to uniquely identify objects in Isar
  final String patientName;
  final String patientId;
  final List<String> smearId;
  final DateTime createdAt;
  // final int noOfCells

  Patient({
    required this.patientName,
    required this.patientId,
    required this.smearId,
    required this.createdAt,
    // required this.noOfCells,
  });

  factory Patient.fromJson(Map<String, dynamic> json) => _$PatientFromJson(json);

  Map<String, dynamic> toJson() => _$PatientToJson(this);
}
