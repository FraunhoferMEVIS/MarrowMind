import 'dart:io';

import 'package:flutter/material.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/reports/presentation/widgets/report_export_sheet.dart';
import 'package:marrowmind/modules/reports/presentation/widgets/report_widget.dart';
import 'package:marrowmind/modules/reports/utils/build_pdf.dart';
import 'package:marrowmind/modules/reports/utils/capture_chart_as_png.dart';
import 'package:marrowmind/modules/reports/utils/share_report_file.dart';
import 'package:marrowmind/modules/shared/utils/compute_smear_distribution.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class ReportScreen extends StatefulWidget {
  final String patientId;
  final String patientName;
  final List<Roi> rois;

  const ReportScreen({
    super.key,
    required this.patientId,
    required this.patientName,
    required this.rois,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  /// The chart key must live here because the screen owns the export flow.
  final GlobalKey _chartKey = GlobalKey();

  final GlobalKey _exportKey = GlobalKey();

  Future<void> sharePdf() async {
    File? pdfFile;

    // Show a small blocking loader while capturing the chart and building the PDF.
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      transitionDuration: const Duration(milliseconds: 120),
      pageBuilder: (_, __, ___) => const Center(
        child: CircularProgressIndicator(color: kAccentSuccess),
      ),
    );

    try {
      /// Capture the chart widget as PNG bytes.
      final chartBytes = await captureChartAsPng(_chartKey);

      if (chartBytes == null) {
        throw Exception('Could not capture chart image');
      }

      /// Build the PDF file from the captured chart image
      pdfFile = await buildPdf(
        chartImageBytes: chartBytes,
        patientName: widget.patientName,
        patientId: widget.patientId,
      );

      // Resolve file size, right after building the file.
      int? fileSizeBytes;
      final exists = await pdfFile.exists();
      if (exists) {
        fileSizeBytes = await pdfFile.length();
      }

      if (!mounted) return;
      /// Close the loading spinner before showing the export sheet
      Navigator.of(context, rootNavigator: true).pop();

      final smear = computeSmearDistribution(widget.patientId, widget.rois);

      /// Ask the user to confirm sharing the generated file
      final approved = await reportExportSheet(
        context: context,
        patientName: widget.patientName,
        patientId: widget.patientId,
        cellCount: smear.totalCells,
        totalROI: smear.totalRegions,
        exportFile: pdfFile,
        fileSizeBytes: fileSizeBytes,
      );

      if (approved == true) {
        await shareReportFile(
          exportFile: pdfFile,
          subject: 'MarrowMind Report: ${widget.patientId}',
          text: 'Attached is the PDF report for this patient.',
        );
      }
    } catch (e) {
      if (!mounted) return;

      /// Make sure the spinner is closed if anything fails.
      Navigator.of(context, rootNavigator: true).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to prepare export: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final smear = computeSmearDistribution(widget.patientId, widget.rois);

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        backgroundColor: kAppBar,
        centerTitle: true,
        iconTheme: const IconThemeData(color: kTextPrimary),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_outlined, size: 22), // custom back icon
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (smear.cellCounts.isNotEmpty) IconButton(
            icon: const Icon(Icons.share_outlined,size: 22),
            tooltip: 'Share Report',
            onPressed: sharePdf, // calls the function when the button is pressed.
            // sharePdf() would be WRONG as it would be called immediately"
          ),
          IconButton(
            icon: const Icon(Icons.home_outlined,size: 22),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      body: ReportWidget(
        patientId: widget.patientId,
        patientName: widget.patientName,
        rois: widget.rois,
        chartKey: _chartKey,
      ),
    );
  }
}
