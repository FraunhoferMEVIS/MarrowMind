import 'dart:io';

import 'package:flutter/material.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';

Future<bool?> resultExportSheet({
  required BuildContext context,
  required String patientName,
  required String patientId,
  required int imageCount,
  required File exportFile,
}) async {
  String _fmtBytes(int b) {
    const kb = 1024, mb = 1024 * 1024;
    if (b >= mb) return '${(b / mb).toStringAsFixed(1)} MB';
    if (b >= kb) return '${(b / kb).toStringAsFixed(0)} KB';
    return '$b B';
  }

  Future<int?> _fileSize() async {
    try {
      if (await exportFile.exists()) {
        return await exportFile.length();
      }
    } catch (_) {}
    return null;
  }

  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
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

              // Header
              Align(
                alignment: Alignment.center,
                child: Text(
                  'Export Case',
                  style: TextStyle(fontSize: Constants.fontSizeS),
                ),
              ),

              const SizedBox(height: 8),

              // Summary chips
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                direction: Axis.horizontal,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SummaryChip(
                    icon: Icons.person_2_outlined,
                    label: patientName,
                  ),
                  _SummaryChip(
                    icon: Icons.numbers_outlined,
                    label: patientId,
                  ),
                  _SummaryChip(
                    icon: Icons.image_outlined,
                    label: '$imageCount image${imageCount == 1 ? '' : 's'}',
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // File card
              _FileCard(
                path: exportFile.path,
                extensionLabel: '.marrowmind',
                sizeFuture: _fileSize(),
                fmtBytes: _fmtBytes,
              ),

              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Actions
              Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FutureBuilder<int?>(
                    future: _fileSize(),
                    builder: (context, snap) {
                      final enabled =
                          (snap.connectionState == ConnectionState.done) &&
                              (snap.data != null) &&
                              (snap.data! > 0);
                      return FilledButton.icon(
                        onPressed:
                            enabled ? () => Navigator.of(ctx).pop(true) : null,
                        label: Text('Share'),
                      );
                    },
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

/// Small “pill” summary chip used in the sheet.
class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SummaryChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.secondaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

/// File info row with extension badge + file name + async size.
class _FileCard extends StatelessWidget {
  final String path;
  final String extensionLabel; // ".marrowmind"
  final Future<int?> sizeFuture;
  final String Function(int) fmtBytes;

  const _FileCard({
    required this.path,
    required this.extensionLabel,
    required this.sizeFuture,
    required this.fmtBytes,
  });

  @override
  Widget build(BuildContext context) {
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
          FutureBuilder<int?>(
            future: sizeFuture,
            builder: (context, snap) {
              final sizeText = (snap.connectionState == ConnectionState.done &&
                      snap.data != null)
                  ? fmtBytes(snap.data!)
                  : '…';
              return Text(
                sizeText,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ExtBadge extends StatelessWidget {
  final String label;

  const _ExtBadge({required this.label});

  @override
  Widget build(BuildContext context) {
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
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
