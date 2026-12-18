import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';

/// we use pw
/// because pdf/widgets.dart has its own widgets, separate from Flutter widgets.
/// PDF widgets → pw.Text, pw.Column, etc.
import 'package:pdf/widgets.dart' as pw;

Future<File> buildPdf({
  required Uint8List chartImageBytes,
  required String patientName,
  required String patientId,
}) async {

  // creates an empty in-memory PDF document to add pages to
  final pdf = pw.Document();

  // wrap the raw PNG bytes so the pdf package can render it as an image
  final chartImage = pw.MemoryImage(chartImageBytes);

  if (kDebugMode) {
    debugPrint('Chart image bytes in buildPdf: ${chartImageBytes.length}');
  }

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (context) {
        // pw.* widgets mirror Flutter widgets but render to PDF instead of the screen
        return pw.Padding(
          padding: const pw.EdgeInsets.all(24),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Report',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text('Patient: $patientName'),
              pw.Text('Patient ID: $patientId'),
              pw.SizedBox(height: 24),
              pw.Text(
                'Cell Classes Distribution Chart',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              // embed the captured chart PNG into the PDF
              pw.Image(
                chartImage,
                /// height and width must be explicitly defined,
                /// otherwise dart_pdf cannot resolve the dimensions
                /// and the image will be silently skipped
                width: 500,
                height: 300,
                fit: pw.BoxFit.contain,
              ),
              pw.SizedBox(height: 16),
              pw.Text(
                'Generated from MarrowMind',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
        );
      },
    ),
  );

  // pdf.save() serialises the document into raw bytes, must be done before writing to disk
  final pdfBytes = await pdf.save();

  // getTemporaryDirectory() returns the OS temp folder, suitable for files shared externally
  // but not guaranteed to persist long-term
  final dir = await getTemporaryDirectory();

  // sanitise the patient ID so it's safe to use as a file name
  // e.g. "John/Doe 123" → "John_Doe_123"
  final safePatientId = patientId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  final path = '${dir.path}/marrowmind_report_$safePatientId.pdf';
  final file = File(path);

  // guard in case the temp directory doesn't exist yet (rare but possible on some devices)
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }

  await file.create(recursive: true); // create the file on disk if it doesn't exist
  await file.writeAsBytes(pdfBytes, flush: true); // flush: true ensures bytes are fully written before returning

  return file;
}