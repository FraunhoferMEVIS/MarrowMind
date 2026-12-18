import 'package:marrowmind/modules/home/domain/image_result.dart';

enum ProcessingStage {
  queued,
  detecting,
  cropping,
  classifying,
  saving,
  done,
  error,
  canceled
}

class ProcessingTask {
  final String imagePath;
  final String patientId;
  final ProcessingStage stage;
  final int progress; // 0..100
  final String? message; // e.g., “Classifying 42 cells…”
  final ImageResult? result;
  final String? error;

  ProcessingTask({
    required this.imagePath,
    required this.patientId,
    required this.stage,
    required this.progress,
    this.message,
    this.result,
    this.error,
  });

  ProcessingTask copyWith({
    ProcessingStage? stage,
    int? progress,
    String? message,
    ImageResult? result,
    String? error,
  }) =>
      ProcessingTask(
        imagePath: imagePath,
        patientId: patientId,
        stage: stage ?? this.stage,
        progress: progress ?? this.progress,
        message: message ?? this.message,
        result: result ?? this.result,
        error: error ?? this.error,
      );
}
