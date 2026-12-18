import 'dart:convert';
import 'dart:typed_data';

import 'package:marrowmind/modules/results/domain/class_group.dart';

/// Build class buckets from raw strings + patches. Sorted by count desc.
List<ClassGroup> buildGroups(List<String> raw, List<Uint8List> patches) {
  final Map<String, List<int>> indicesByKey = {};
  for (var i = 0; i < raw.length; i++) {
    final key = extractClassKey(raw[i]); // snake_case or given raw key
    indicesByKey.putIfAbsent(key, () => []).add(i);
  }
  final groups = indicesByKey.entries.map((e) {
    final key = e.key;
    return ClassGroup(
      key: key,
      title: humanize(key), // "myeloblast" → "Myeloblast"
      indices: e.value,
    );
  }).toList();

  groups.sort((a, b) => b.count.compareTo(a.count));
  return groups;
}

/// Robustly extract class name from "Detected: <label> with XX% confidence".
/// Falls back to the whole string if the format is unexpected.
String extractClassKey(String s) {
  final re = RegExp(r'Detected:\s*(.+?)\s*(?:with|$)', caseSensitive: false);
  final m = re.firstMatch(s);
  final raw = (m != null) ? m.group(1)! : s;
  // keep keys consistent with model output
  return raw.trim();
}

String humanize(String key) {
  // snake_case → Title Case
  return key
      .replaceAll('_', ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

/// Decodes a JSON string into a list of strings. Returns [] on failure.
List<String> safeDecodeStringList(String jsonStr) {
  try {
    final decoded = jsonDecode(jsonStr);
    if (decoded is List) {
      return decoded.map((e) => e.toString()).toList();
    }
  } catch (_) {}
  return const [];
}

/// Decodes a nullable JSON string into a nullable string list of fixed length.
/// Null input or decode failure yields a list of [fallbackLength] nulls.
List<String?> safeDecodeNullableStringList(String? jsonStr, {
  required int fallbackLength,
}) {
  if (jsonStr == null || jsonStr.isEmpty) {
    return List<String?>.filled(fallbackLength, null);
  }

  try {
    final decoded = jsonDecode(jsonStr);
    if (decoded is List) {
      return List<String?>.generate(
        fallbackLength,
        // Out-of-bounds slots default to null
            (i) => i < decoded.length ? decoded[i]?.toString() : null,
      );
    }
  } catch (_) {}

  return List<String?>.filled(fallbackLength, null);
}