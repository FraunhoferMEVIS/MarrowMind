import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';

Future<bool?> reportExportSheet({
  required BuildContext context,
  required String patientName,
  required String patientId,
  required int cellCount,
  required int totalROI,
  required File exportFile,
  required int? fileSizeBytes,
}) async {
  // helper to format raw bytes into human-readable size (e.g. 204800 → "200 KB")
  String fmtBytes(int bytes) {
    const kb = 1024;
    const mb = 1024 * 1024;

    if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
    if (bytes >= kb) return '${(bytes / kb).toStringAsFixed(0)} KB';
    return '$bytes B';
  }

  // only allow sharing if the file actually exists and has content
  final canShare = fileSizeBytes != null && fileSizeBytes > 0;

  // showModalBottomSheet returns a Future<bool?> —
  // true = user tapped Share, false = Cancel, null = dismissed by swiping down
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true, // lets the sheet grow taller if needed
    useRootNavigator: true, // ensures the sheet appears above any nested navigators
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // drag handle
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // header
              Align(
                alignment: Alignment.center,
                child: Text(
                  'Share Report',
                  style: TextStyle(fontSize: Constants.fontSizeS),
                ),
              ),

              const SizedBox(height: 12),

              // file preview card showing name, extension badge, and size
              _FileCard(
                path: exportFile.path,
                extensionLabel: '.pdf',
                fileSizeText: fileSizeBytes != null
                    ? fmtBytes(fileSizeBytes)
                    : 'Unknown size',
              ),

              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // actions row
              Row(
                children: [
                  TextButton(
                    // pop(false) tells the caller the user cancelled
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    // null onPressed disables the button in Flutter — used when file isn't ready
                    onPressed: canShare ? () => Navigator.of(ctx).pop(true) : null,
                    label: const Text('Share'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// File info row showing extension badge, file name, and resolved file size.
class _FileCard extends StatelessWidget {
  final String path;
  final String extensionLabel;
  final String fileSizeText;

  const _FileCard({
    required this.path,
    required this.extensionLabel,
    required this.fileSizeText,
  });

  @override
  Widget build(BuildContext context) {
    // extract just the file name from the full path
    // e.g. "/data/user/files/report.pdf" → "report.pdf"
    final fileName = path.split(Platform.pathSeparator).last;

    final border = OutlineInputBorder(
      borderSide: BorderSide(color: Colors.grey.withOpacity(0.25)),
      borderRadius: BorderRadius.circular(12),
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: ShapeDecoration(
        shape: border,
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withOpacity(0.25),
      ),
      child: Row(
        children: [
          _ExtBadge(label: extensionLabel),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              fileName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            fileSizeText,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small coloured badge showing the file extension (e.g. ".pdf", ".csv").
class _ExtBadge extends StatelessWidget {
  final String label;

  const _ExtBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    // pull colours from the app theme so the badge adapts to light/dark mode automatically
    final bg = Theme.of(context).colorScheme.primaryContainer;
    final fg = Theme.of(context).colorScheme.onPrimaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: fg,
          // tabularFigures makes all characters the same width so
          // ".pdf" and ".csv" take up identical space — prevents layout shifts
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}