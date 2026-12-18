import 'dart:io';
import 'package:share_plus/share_plus.dart';

/// Shares a file using the native OS share sheet (e.g. WhatsApp, email, etc.)
/// uses the share plus library

Future<void> shareReportFile({
  required File exportFile,
  String? subject, // email subject (optional, used by mail apps)
  String? text,    // body text shown alongside the file
}) async {
  await Share.shareXFiles(
    [XFile(exportFile.path)], // XFile wraps the file path for the share plugin
    subject: subject,
    text: text,
  );
}