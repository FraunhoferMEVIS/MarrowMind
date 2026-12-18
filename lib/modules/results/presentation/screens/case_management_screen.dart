import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/results/domain/export_type.dart';
import 'package:marrowmind/modules/results/presentation/widgets/export_type_sheet.dart';
import 'package:marrowmind/modules/results/utils/build_csv.dart';
import 'package:marrowmind/modules/results/utils/build_case.dart';
import 'package:marrowmind/modules/patient/utils/providers.dart';
import 'package:marrowmind/modules/results/presentation/widgets/case_management_widget.dart';
import 'package:marrowmind/modules/results/presentation/widgets/result_export_sheet.dart';
import 'package:marrowmind/modules/results/utils/share_case_file.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class CaseManagementScreen extends ConsumerStatefulWidget {
  final String patientId;
  final String patientName;
  final List<String> smearId;
  final CameraDescription camera;

  const CaseManagementScreen({
    super.key,
    required this.patientId,
    required this.patientName,
    required this.smearId,
    required this.camera,
  });

  ConsumerState<CaseManagementScreen> createState() => _CaseManagementScreenState();
}

class _CaseManagementScreenState extends ConsumerState<CaseManagementScreen> {

  /// rois is a list where every item inside is of type Roi
  Future<void> shareFlow(List<Roi> rois) async {
    if (rois.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No results to share yet')),
      );
      return;
    }

    // ask what the user wants to export
    final kind = await exportTypeSheet(context);
    if (kind == null || !mounted) return;

    // show tiny blocking progress while generating file
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      transitionDuration: const Duration(milliseconds: 120),
      pageBuilder: (_, __, ___) => const Center(
        child: CircularProgressIndicator(color: kAccentSuccess),
      ),
    );

    try {
      // export a case file
      if (kind == ExportType.caseFile) {
        final file = await buildCase(
          patientId: widget.patientId,
          patientName: widget.patientName,
          smearId: widget.smearId,
          rois: rois,
        );

        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop(); // remove spinner

        // open the bottom sheet
        // resultExportSheet returns a boolean
        final approved = await resultExportSheet(
          context: context,
          patientName: widget.patientName,
          patientId: widget.patientId,
          imageCount: rois.length,
          exportFile: file,
        );

        if (approved == true) {
          await shareCaseFile(
            caseFile: file,
            subject: 'MarrowMind Case: ${widget.patientId}',
            text: 'Attached is the exported case (.marrowmind). You can import it into MarrowMind.',
          );
        }
      }

      // export a CSV
      if (kind == ExportType.csv) {
        final csvFile = await buildCsv(
          patientId: widget.patientId,
          patientName: widget.patientName,
          rois: rois,
        );

        Navigator.of(context, rootNavigator: true).pop();

        await shareCaseFile(
          caseFile: csvFile,
          subject: 'MarrowMind CSV: ${widget.patientId}',
          text: 'Detected and classified cells (CSV format).',
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(); // ensure spinner closes
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to prepare export: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    /// subscribe to the provider;
    // ref.watch(...) makes this widget rebuild when the provider value changes
    final resultsStream = ref.watch(patientRoisStreamProvider(widget.patientId));
    final isLoading = resultsStream.isLoading;
    //
    final rois = resultsStream.value ?? <Roi>[];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: kAppBar,
        centerTitle: true,
        iconTheme: const IconThemeData(color: kTextPrimary),
        title: Text(
          widget.patientName,
          style: GoogleFonts.poppins(
            color: kTextPrimary,
            fontWeight: FontWeight.w600,
            fontSize: Constants.fontSizeM,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_outlined, size: 22), // custom back icon
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (isLoading)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.share_outlined, size: 22),
              onPressed: rois.isEmpty ? null : () => shareFlow(rois),
            ),
        ],
      ),
      backgroundColor: kBackground,
      /// .when() renders different UI for the current AsyncValue state:
      // loading, data, or error from ref.watch(...)
      body: resultsStream.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (rois) => CaseManagementWidget(
          camera: widget.camera,
          patientId: widget.patientId,
          patientName: widget.patientName,
          rois: rois,
        ),
      ),
    );
  }
}
