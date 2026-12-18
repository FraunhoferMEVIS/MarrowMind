import 'dart:ui';

/// Represents a detected object with its label, bounding rectangle, and confidence score.
class DetectedObject {
  final String? label;
  final double confidence;
  final Rect boundingBox;

  DetectedObject({
    this.label,
    required this.confidence,
    required this.boundingBox,
  });

  /// Serialize into primitives so it can cross an isolate boundary
  Map<String, dynamic> toJson() => {
        'label': label,
        'confidence': confidence,
        // Rect isn’t itself sendable, so need to break it into numbers
        'left': boundingBox.left,
        'top': boundingBox.top,
        'right': boundingBox.right,
        'bottom': boundingBox.bottom,
      };

  /// Rebuild from the JSON map on the other side
  factory DetectedObject.fromJson(Map<String, dynamic> json) {
    return DetectedObject(
      label: json['label'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      boundingBox: Rect.fromLTRB(
        (json['left'] as num).toDouble(),
        (json['top'] as num).toDouble(),
        (json['right'] as num).toDouble(),
        (json['bottom'] as num).toDouble(),
      ),
    );
  }
}
