import 'package:flutter/material.dart';
import 'package:marrowmind/modules/results/utils/check_duplicate_and_save_imported_case.dart';
import 'package:marrowmind/modules/results/utils/loading_dialogs.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:marrowmind/modules/results/utils/import_case.dart';

Future<void> handleSharedMedia(
  List<SharedMediaFile> files,
  BuildContext context,
) async {
  // exit the function if no files were shared
  if (files.isEmpty) return;

  // filter the received files to find only those with the '.marrowmind' extension
  final cases =
      files.where((f) => f.path.toLowerCase().endsWith('.marrowmind')).toList();

  if (cases.isEmpty) return;

  // since it's often a single file shared, it proceeds with only the first valid file found
  final file = cases.first;

  try {
    final imported = await importCase(file.path);
    final isDuplicateCase = await isDuplicate(imported);

    bool overwrite = true;

    if (isDuplicateCase) {
      overwrite = await showDialog<bool>(
            context: context,
            builder: (_) {
              return AlertDialog(
                title: const Text('Duplicate Case'),
                content: const Text(
                  'This patient already exists. Importing this case will overwrite all existing results. Continue?',
                ),
                actions: [
                  TextButton(
                    child: const Text('Cancel'),
                    onPressed: () => Navigator.pop(context, false),
                  ),
                  ElevatedButton(
                    child: const Text('Overwrite'),
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ],
              );
            },
          ) ??
          false; // user dismissed dialog → treat as cancel
    }

    if (!overwrite) {
      await imported.extractedDir.delete(recursive: true);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Import cancelled')),
      );
      return;
    }

    showLoadingDialog(context);

    await saveImportedCase(
      imported,
      overwrite: overwrite,
      existing: isDuplicateCase,
    );

    hideLoadingDialog(context);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Case Imported Successfully'),
        backgroundColor: kAccentSuccess,
      ),
    );
  } catch (e) {
    hideLoadingDialog(context);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to import case: $e'),
          backgroundColor: kError,
        ),
      );
    }
  }
}
