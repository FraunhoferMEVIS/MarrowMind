import 'package:flutter/material.dart';

import 'helpers.dart';

Future<String?> changeClassDialog({
  required BuildContext context,
  required String currentKey,
  required List<String> options,
}) async {
  String selected = currentKey;

  return showDialog<String>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Change cell class'),
      content: StatefulBuilder(
        builder: (context, setLocalState) {
          return SizedBox(
            width: double.maxFinite,
            child: DropdownButtonFormField<String>(
              initialValue: selected,
              isExpanded: true,
              items: options
                  .map((k) => DropdownMenuItem(
                        value: k,
                        child: Text(
                          humanize(k),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(growable: false),
              onChanged: (v) {
                if (v == null) return;
                setLocalState(() => selected = v);
              },
              decoration: const InputDecoration(
                labelText: 'Class',
                border: OutlineInputBorder(),
              ),
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, selected),
          child: const Text('Change'),
        ),
      ],
    ),
  );
}
