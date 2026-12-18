import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/patient/utils/providers.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

Future<void> deleteResult(
    BuildContext context, WidgetRef ref, Roi roi) async {
  final messenger = ScaffoldMessenger.of(context);

  /// showDialog	is a Function	- Displays a modal dialog and returns a Future<T?>
  /// AlertDialog	is a Widget	- The visual dialog shown inside showDialog
  /// await showDialog<bool> is an Expression - Waits for user action (e.g., true or false)
  /// .pop(value) is a Method - Closes the dialog and passes value back
  final bool confirmed = await showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Delete Result?'),
          content: Text('Are you sure you want to delete this result?\n'
              'This will remove the result permanently.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ) ??
      false;

  if (!confirmed) return;

  final isar = ref.read(isarProvider);
  await isar.writeTxn(() async {
    await isar.rois.delete(roi.id);
  });

  messenger.showSnackBar(
    SnackBar(
      content: Text('Deleted ROI Result'),
      duration: Duration(seconds: 3),
      backgroundColor: kError,
    ),
  );
}
