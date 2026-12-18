import 'package:flutter/material.dart';

Future<bool> confirmAbortDialog(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: const Text('Exit while processing?'),
          content: const Text(
            'Image processing is still running. Leaving this screen will abort it.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Stay'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Abort & Exit'),
            ),
          ],
        ),
      ) ??
      false;
}
