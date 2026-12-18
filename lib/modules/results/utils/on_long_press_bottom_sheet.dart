import 'package:flutter/material.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

import '../presentation/widgets/class_section.dart';

Future<CellAction?> onLongPressBottomSheet(BuildContext context) {
  return showModalBottomSheet<CellAction?>(
    context: context,
    backgroundColor: kSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(16),
      ),
    ),
    builder: (_) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(
              Icons.edit,
              color: kBackground,
            ),
            title: const Text(
              'Change class',
              style: TextStyle(color: kBackground),
            ),
            onTap: () => Navigator.pop(context, CellAction.changeClass),
          ),
          ListTile(
            leading: const Icon(
              Icons.refresh,
              color: kBackground,
            ),
            title: const Text(
              'Reset class',
              style: TextStyle(color: kBackground),
            ),
            onTap: () => Navigator.pop(context, CellAction.resetClass),
          ),
          ListTile(
            leading: const Icon(
              Icons.close,
              color: kBackground,
            ),
            title: const Text(
              'Cancel',
              style: TextStyle(color: kBackground),
            ),
            onTap: () => Navigator.pop(context, null),
          ),
        ],
      ),
    ),
  );
}
