import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the detection status text
final detectionStatusProvider =
    StateProvider<String>((ref) => 'Loading...');

final processedImagesProvider =
    StateProvider<int>((ref) => 0);

/// Per-image processing progress provider
/// 'family`: keyed by `imagePath` so each image has isolated state
/// family makes a parameterized provider:
/// one provider definition that can create many independent instances,
/// each keyed by an argument that is passed, in this case -> imagePath
final imageProgressProvider =
    StateProvider.autoDispose.family<String, String>((ref, imagePath) => '0%');

final imageStatusProvider =
    StateProvider.autoDispose.family<String, String>((ref, imagePath) => 'Processing');