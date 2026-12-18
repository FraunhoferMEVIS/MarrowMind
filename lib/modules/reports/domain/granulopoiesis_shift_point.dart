import 'package:marrowmind/modules/reports/utils/granulo_shift_distribution.dart';
import 'package:fl_chart/fl_chart.dart';

/// A single data point on the maturation shift chart.
// Represents one maturity stage (e.g. "band") and what percentage of
// all granulopoiesis cells fell into that stage.
class GranulopoiesisShiftPoint {
  final String bucket;
  final double percent;

  const GranulopoiesisShiftPoint({
    required this.bucket,
    required this.percent,
  });
}

// Orchestrates the three-step pipeline that turns raw cell counts into
// a list of shift points, one per maturity stage in biological order.
List<GranulopoiesisShiftPoint> buildGranulopoiesisShiftDistribution(
    Map<String, int> counts) {
  // 1. Keep only granulopoiesis cell classes
  final granuloCounts = granulopoiesisCounts(counts);

  // 2. Collapse detailed classes into maturity buckets
  //    e.g. neutrophilic_band + eosinophilic_band → band: 4
  final bucketCounts = buildGranulopoiesisShiftBucketCounts(granuloCounts);

  // 3. Convert bucket counts into percentages of granulopoiesis total
  //    e.g. band: 4 out of 20 total → band: 20.0%
  final percentages = buildGranulopoiesisShiftPercentages(bucketCounts);

  // 4. Return points in fixed biological order
  //    (blast → promyelocyte → myelocyte → metamyelocyte → band → segmented)
  return granulopoiesisShiftBuckets.map((bucket) {
    return GranulopoiesisShiftPoint(
      bucket: bucket,
      percent: percentages[bucket] ?? 0,
    );
  }).toList();
}
