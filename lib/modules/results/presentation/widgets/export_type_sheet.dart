import 'package:flutter/material.dart';
import 'package:marrowmind/modules/results/domain/export_type.dart';

Future<ExportType?> exportTypeSheet(BuildContext context) {
  return showModalBottomSheet<ExportType>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ExportOption(
                icon: Icons.cases_outlined,
                title: 'Case File',
                subtitle: 'Re-importable into MarrowMind',
                onTap: () => Navigator.pop(ctx, ExportType.caseFile),
              ),
              const SizedBox(height: 8),
              _ExportOption(
                icon: Icons.table_chart_outlined,
                title: 'CSV Spreadsheet',
                subtitle: 'For Excel / Google Sheets',
                onTap: () => Navigator.pop(ctx, ExportType.csv),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              )
            ],
          ),
        ),
      );
    },
  );
}

class _ExportOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ExportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        onTap: onTap,
      ),
    );
  }
}
