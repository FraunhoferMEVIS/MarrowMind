import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:marrowmind/modules/reports/utils/cell_class_bar_data.dart';
import 'package:marrowmind/modules/reports/utils/cell_lineage_label_and_color.dart';
import 'package:marrowmind/modules/reports/utils/cell_lineage_mapping.dart';
import 'package:marrowmind/modules/results/domain/smear_distribution.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

/// Vertical bar chart showing absolute counts for every detected cell type.
/// Bars are colour-coded by lineage; a legend is shown beneath the chart.
Widget buildCellClassBarChart(SmearDistribution smear) {
  // map of cell type -> count, e.g. {"Blast": 3, "Neutrophil": 12}
  final counts = smear.cellCounts;

  /// Convert raw map entries into chart-ready data objects.
  final List<CellClassBarData> chartData = counts.entries.map((entry) {
    final cellType = entry.key; // e.g. "Blast"
    final count = entry.value; // e.g. 3

    // look up lineage group from cell_lineage_mapping.dart
    final lineage = lineageOf(
      cellType,
    );

    return CellClassBarData(
      cellType: cellType,
      count: count,
      lineage: lineage,
      color: lineage.color, // color is derived from the lineage, not set manually
    );
  }).toList();

  /// Sort bars so the most frequent cell classes appear first
  chartData.sort((a, b) => b.count.compareTo(a.count));

  /// Convert the chart data into fl_chart BarChartGroupData objects.
  // fl_chart requires each bar to have an x position (integer).
  // Since chartData is a list, asMap() is used to
  // convert the list to a Map i.e. {0: item, 1: item, ...} so we can use the index as x.
  final barGroups = chartData.asMap().entries.map((entry) {
    final index = entry.key; // x position of the bar
    final item = entry.value;

    return BarChartGroupData(
      x: index, // where on the x-axis the bar group lives
      barRods: [
        BarChartRodData(
          toY: item.count.toDouble(), // bar height = cell count
          color: item.color,
          width: 12,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(1),
          ),
        ),
      ],
    );
  }).toList();

  /// uniques lineages for building the cell legend
  /// creates a Set using {}, so duplicates are removed
  final uniqueLineages = {
    for (final item in chartData) item.lineage,
    // .toList converts the Set to a List
  }.toList()
    ..sort((a, b) {
      if (a.label == 'Other') return 1; // push 'other' to end
      if (b.label == 'Other') return -1;
      return 0; // keep everything else in original order
    });

  /// Actual Chart
  return Column(
    children: [
      SizedBox(
        height: 500,
        child: BarChart(
          BarChartData(
            barGroups: barGroups,
            /// Show cell name and count when a bar is tapped
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  final item =
                      chartData[group.x]; // get the CellClassBarData at this x
                  return BarTooltipItem(
                    '${displayCellClassName(item.cellType)}\n${item.count}',
                    // cell name + count
                    const TextStyle(color: Colors.white, fontSize: 12),
                  );
                },
              ),
            ),
            titlesData: FlTitlesData(
              /// must be defined to hide top and right titles
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),

              /// bottom titles
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 220,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();

                    // Safety check: fl_chart may ask for titles outside the list
                    if (index < 0 || index >= chartData.length) {
                      return const SizedBox.shrink();
                    }

                    final item = chartData[index];

                    return SideTitleWidget(
                      meta: meta,
                      space: 8,
                      child: RotatedBox(
                        // -1 = 90° counter-clockwise (reads bottom-up)
                        quarterTurns: -1,
                        child: Text(
                          displayCellClassName(item.cellType),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: kSurface,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              /// left titles
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  getTitlesWidget: (value, meta) {
                    final intValue = value.toInt();

                    // only show labels at 0, 10, 20, 30, ...
                    if (intValue % 10 != 0) {
                      return const SizedBox.shrink();
                    }

                    return Text(
                      intValue.toString(),
                      style: const TextStyle(
                        fontSize: 10,
                        color: kSurface,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),

      /// Lineage LEGEND
      Wrap(
        spacing: 12,
        runSpacing: 6,
        children: uniqueLineages.map((lineage) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: lineage.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                lineage.label,
                style: const TextStyle(fontSize: 11, color: kSurface),
              ),
            ],
          );
        }).toList(),
      ),
    ],
  );
}

/// display-label helper to format cell key to cell name
String displayCellClassName(String key) {
  return key.split('_').map((word) {
    if (word.isEmpty) return word;
    return word[0].toUpperCase() + word.substring(1);
  }).join(' ');
}
