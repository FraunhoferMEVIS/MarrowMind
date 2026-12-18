import 'package:flutter/material.dart';
import 'package:marrowmind/modules/home/domain/roi.dart';
import 'package:marrowmind/modules/reports/presentation/visualizations/build_cell_class_bar_chart.dart';
import 'package:marrowmind/modules/reports/presentation/visualizations/build_granulo_shift_bar_chart.dart';
import 'package:marrowmind/modules/reports/presentation/visualizations/build_nested_donut_chart.dart';
import 'package:marrowmind/modules/shared/utils/compute_smear_distribution.dart';
import 'package:marrowmind/modules/shared/utils/constants.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

import 'meta_text.dart';

class ReportWidget extends StatefulWidget {
  final String patientId;
  final String patientName;
  final List<Roi> rois;
  final GlobalKey chartKey;

  const ReportWidget({
    super.key,
    required this.patientId,
    required this.patientName,
    required this.rois,
    required this.chartKey,
  });

  @override
  State<ReportWidget> createState() => _ReportWidgetState();
}

class _ReportWidgetState extends State<ReportWidget> {
  @override
  Widget build(BuildContext context) {
    final smear = computeSmearDistribution(widget.patientId, widget.rois);

    return SingleChildScrollView(
      padding: const EdgeInsets.only(
        left: 16,
        right: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// Patient header
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.patientName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: kSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  MetaText('ID ${widget.patientId}'),
                  MetaText('${smear.totalRegions} ROIs'),
                  MetaText('${smear.totalCells} cells'),
                ],
              ),
            ],
          ),
          const Divider(height: 12),

          if (smear.cellCounts.isEmpty)
            const Center(
              child: Text(
                'No cell data available',
                style: TextStyle(
                  color: kSurface,
                  fontSize: Constants.fontSizeS,
                ),
              ),
            )
          else ...[
            /// ── 1. Cell-class bar chart (all types, colour by lineage)
            // Wrap the chart in a RepaintBoundary to capture just this widget
            // as an image later when exporting the report as a PDF.
            RepaintBoundary(
              key: widget.chartKey, // to identify the widget
              child: Container(
                color: kBackground, // important for export
                padding: const EdgeInsets.all(16),
                //child: buildCellClassBarChart(smear),
                child: Column(
                  children: [
                    buildCellClassBarChart(smear),
                    const Divider(height: 32),
                    buildNestedDonutChart(smear),
                    const Divider(height: 32),
                    buildGranuloShiftBarChart(smear),
                    const Divider(height: 52),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
