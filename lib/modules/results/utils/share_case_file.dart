import 'dart:io';
import 'package:share_plus/share_plus.dart';
import 'package:path/path.dart' as p;

/// This file is technically a zip under the hood (same structure, same compression),
/// but we give it a .marrowmind extension so it's branded to the app.
/// The mimeType: 'application/zip' just tells the OS how to handle it when sharing
/// — the filename and extension the recipient sees is whatever caseFile.path ends with,
/// which would be .marrowmind.
///
/// So the user shares/receives e.g. case_001.marrowmind, not case_001.zip — even though
/// if renamed to .zip it could be opened with any zip tool.

/// Share a .marrowmind (zip) case file. Extra attachments can be passed as well.
Future<void> shareCaseFile({
  required File caseFile,
  String? subject, // shows as email subject
  String? text, // body text
}) async {
  final all = <XFile>[
    XFile(
      caseFile.path,
      name: p.basename(caseFile.path),
      mimeType: 'application/zip',
    ),
    // add extras implementation if needed
  ];

  await Share.shareXFiles(
    all,
    subject: subject,
    text: text,
  );
}
