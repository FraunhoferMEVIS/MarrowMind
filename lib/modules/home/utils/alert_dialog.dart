import 'package:flutter/material.dart';

AlertDialog buildAlertDialog(BuildContext context, VoidCallback onDelete) {
  return AlertDialog(
    title: const Text('Delete Image'),
    content: const Text(
        'Are you sure you want to delete this captured image and all its results? '
        'This action cannot be undone.'),
    actions: <Widget>[
      TextButton(
        onPressed: () => Navigator.pop(context, 'Cancel'),
        child: const Text('Cancel'),
      ),
      ElevatedButton(
        onPressed: () {
          onDelete();
          Navigator.pop(context, 'OK');
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
        child: const Text('Delete'),
      ),
    ],
  );
}
