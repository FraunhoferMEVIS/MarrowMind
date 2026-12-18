import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/reports/presentation/screens/report_screen.dart';
import 'package:marrowmind/modules/results/presentation/screens/image_details_screen.dart';
import 'package:marrowmind/modules/results/presentation/widgets/result_row.dart';
import 'package:marrowmind/modules/results/utils/delete_result.dart';
import 'package:marrowmind/modules/results/utils/open_stored_result.dart';
import 'package:marrowmind/modules/shared/utils/compute_smear_distribution.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

class CaseManagementWidget extends ConsumerStatefulWidget {
  final CameraDescription camera;
  final String patientId;
  final String patientName;
  final List<Roi> rois;

  const CaseManagementWidget({
    super.key,
    required this.camera,
    required this.patientId,
    required this.patientName,
    required this.rois,
  });

  @override
  ConsumerState<CaseManagementWidget> createState() =>
      _PatientAllResultsWidgetState();
}

class _PatientAllResultsWidgetState extends ConsumerState<CaseManagementWidget> {
  final String noResults = "No Results Yet";
  final String report = "Reports";

  @override
  Widget build(BuildContext context) {
    final roiTitle = '${widget.rois.length} ROI${widget.rois.length == 1 ? '' : 's'}';
    final smear = computeSmearDistribution(widget.patientId, widget.rois);

    /// Headers
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(

          children: [

            /// Total ROIs
            Padding(
              padding: const EdgeInsets.only(left: 16.0),
              child: Text(
                roiTitle,
                style: GoogleFonts.poppins(
                  color: kTextPrimary,
                  fontWeight: FontWeight.w400,
                  fontSize: Constants.fontSizeS,
                ),
              ),
            ),

            /// Total Cells
            Padding(
              padding: const EdgeInsets.only(left: 16.0),
              child: Text(
                '${smear.totalCells} cells',
                style: GoogleFonts.poppins(
                  color: kTextPrimary,
                  fontWeight: FontWeight.w400,
                  fontSize: Constants.fontSizeS,
                ),
              ),
            ),

            const Spacer(),

            /// Nav to Report Screen
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ReportScreen(
                      patientId: widget.patientId,
                      patientName: widget.patientName,
                      rois: widget.rois,
                    ),
                  ),
                );
              },
              icon: const Icon(
                Icons.bar_chart_outlined,
                size: 16,
                color: kAccentSuccess,
              ),
              label: Text(
                report,
                style: GoogleFonts.poppins(
                  fontSize: Constants.fontSizeS,
                  fontWeight: FontWeight.w400,
                  color: kAccentSuccess,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        /// Results
        /// Give the list bounded height
        Expanded(
          child: ListView.separated(
            itemCount: widget.rois.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final roi = widget.rois[i];
              final index = i + 1;
              return Padding(
                padding:
                    const EdgeInsets.only(left: 16.0, right: 15.0, bottom: 2),
                child: Slidable(
                  key: ValueKey(roi.id), // keep slidable state stable
                  closeOnScroll: true,
                  endActionPane: ActionPane(
                    motion: const DrawerMotion(),
                    extentRatio: 0.25, // width of the actions
                    children: [
                      SlidableAction(
                        onPressed: (ctx) async {
                          await deleteResult(context, ref, roi);
                        },
                        autoClose: true,
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        icon: Icons.delete_outline,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 1.0),
                    child: ResultRow(
                      roi: roi,
                      index: index,
                      onOpen: () async {
                        showGeneralDialog(
                          context: context,
                          barrierDismissible: false,
                          transitionDuration: const Duration(milliseconds: 150),
                          pageBuilder: (_, __, ___) => const Center(
                            child: CircularProgressIndicator(
                                color: kAccentSuccess),
                          ),
                          transitionBuilder: (_, anim, __, child) =>
                              FadeTransition(opacity: anim, child: child),
                        );

                        try {
                          final result = await openStoredResult(context, roi); // heavy work
                          if (!context.mounted) return;

                          // Remove spinner BEFORE pushing the next route
                          Navigator.of(context, rootNavigator: true).pop();

                          // Push new route
                          await Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => ImageDetailsScreen(result: result),
                            ),
                          );
                        } catch (e) {
                          if (context.mounted) {
                            Navigator.of(context, rootNavigator: true).pop(); // ensure spinner goes away
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to open result: $e'),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
