class SmearDistribution {
  final String patientId;
  final int totalCells;
  final int totalRegions;
  final Map<String, int> cellCounts;

  SmearDistribution(
    this.patientId,
    this.totalCells,
    this.totalRegions,
    this.cellCounts,
  );
}
