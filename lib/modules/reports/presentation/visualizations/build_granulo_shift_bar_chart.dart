import 'package:flutter/material.dart';
import 'package:marrowmind/modules/reports/domain/granulopoiesis_shift_point.dart';
import 'package:marrowmind/modules/results/domain/smear_distribution.dart';
import 'package:marrowmind/modules/shared/utils/theme.dart';

/// Builds a horizontal bar chart showing the maturity distribution of granulopoiesis cells.
/// Each bar = one maturity stage (blast → segmented), with its width proportional to
/// what percentage of granulopoiesis cells are at that stage.
Widget buildGranuloShiftBarChart(SmearDistribution smear) {
  // Run the full pipeline: raw counts → bucket counts → percentages → shift points.
  final distribution = buildGranulopoiesisShiftDistribution(smear.cellCounts);

  // If every stage is 0%, there's nothing meaningful to show.
  final hasAnyGranuloData = distribution.any((point) => point.percent > 0);
  if (!hasAnyGranuloData) {
    return const Text(
      'No granulopoiesis data available.',
      style: TextStyle(color: kSurface),
    );
  }

  // Find the highest percentage across all stages — this becomes the "full width" value.
  // e.g. if the tallest bar is 63%, all other bars are drawn relative to that.
  final maxPercent = distribution
      .map((point) => point.percent)
      .fold<double>(0, (max, value) => value > max ? value : max);

  // Round up to the nearest 10 so the chart has a clean upper bound.
  // e.g. maxPercent = 63% → chartMaxPercent = 70.0
  final chartMaxPercent = ((maxPercent / 10).ceil() * 10).toDouble();

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      /// title
      const Text(
        'Granulopoiesis Maturity Distribution',
        style: TextStyle(
          color: kSurface,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 4),
      /// subtitle
      Text(
        'Immature → Mature',
        style: TextStyle(
          color: kSurface.withValues(alpha: 0.75),
          fontSize: 12,
        ),
      ),
      const SizedBox(height: 16),

      // One row per maturity stage, in biological order (blast first, segmented last).
      ...distribution.map((point) {

        // widthFactor is a 0.0–1.0 value that FractionallySizedBox uses to set bar width.
        // e.g. point.percent = 35, chartMaxPercent = 70 → widthFactor = 0.5 (half width)
        final widthFactor =
        chartMaxPercent == 0 ? 0.0 : point.percent / chartMaxPercent;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              /// Stage label on the left (fixed 120px wide so all bars line up)
              SizedBox(
                width: 120,
                child: Text(
                  _displayGranulopoiesisShiftBucket(point.bucket),
                  style: const TextStyle(
                    color: kSurface,
                    fontSize: 12,
                  ),
                ),
              ),

              /// The bar itself: a faint background track with a colored fill on top.
              /// ClipRRect crops both layers to rounded corners together.
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Stack(
                    children: [
                      // Background track — always full width, very faint
                      Container(
                        height: 18,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                      // Colored fill — width is driven by widthFactor (0.0 to 1.0)
                      FractionallySizedBox(
                        widthFactor: widthFactor,
                        child: Container(
                          height: 18,
                          decoration: BoxDecoration(
                            color: Colors.amber,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              /// Percentage label on the right (fixed 52px so labels stay aligned)
              SizedBox(
                width: 52,
                child: Text(
                  '${point.percent.toStringAsFixed(1)}%',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: kSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    ],
  );
}

/// Converts the internal bucket key into a human-readable label for the chart.
/// Falls back to the raw key string if an unrecognised bucket somehow appears.
String _displayGranulopoiesisShiftBucket(String bucket) {
  switch (bucket) {
    case 'blast':
      return 'Blasts';
    case 'promyelocyte':
      return 'Promyelocyte';
    case 'myelocyte':
      return 'Myelocyte';
    case 'metamyelocyte':
      return 'Metamyelocyte';
    case 'band':
      return 'Band Cell';
    case 'segmented':
      return 'Segmented';
    default:
      return bucket;
  }
}