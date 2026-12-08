/// Monthly emission aggregation point inside `calculation_snapshots.monthly_series_json`.
class MonthlyEmissionPoint {
  final DateTime month;
  final double scope1Kg;
  final double scope2Kg;
  final double scope3Kg;
  final double grossKg;
  final double offsetKg;
  final double netKg;

  const MonthlyEmissionPoint({
    required this.month,
    required this.scope1Kg,
    required this.scope2Kg,
    required this.scope3Kg,
    required this.grossKg,
    required this.offsetKg,
    required this.netKg,
  });

  factory MonthlyEmissionPoint.fromJson(Map<String, dynamic> json) {
    return MonthlyEmissionPoint(
      month: DateTime.parse(json['month'] as String),
      scope1Kg: (json['scope1_kg'] as num?)?.toDouble() ?? 0.0,
      scope2Kg: (json['scope2_kg'] as num?)?.toDouble() ?? 0.0,
      scope3Kg: (json['scope3_kg'] as num?)?.toDouble() ?? 0.0,
      grossKg: (json['gross_kg'] as num?)?.toDouble() ?? 0.0,
      offsetKg: (json['offset_kg'] as num?)?.toDouble() ?? 0.0,
      netKg: (json['net_kg'] as num?)?.toDouble() ?? 0.0,
    );
  }

  double get grossTons => grossKg / 1000.0;
  double get offsetTons => offsetKg / 1000.0;
  double get netTons => netKg / 1000.0;
}

/// Verified emission calculation snapshot mapped 1:1 to `public.calculation_snapshots`.
class CalculationSnapshot {
  final String? id;
  final String institutionId;
  final String reportingPeriodId;
  final double scope1Kg;
  final double scope2Kg;
  final double scope3Kg;
  final double grossEmissionsKg;
  final double totalOffsetsKg;
  final double netEmissionsKg;
  final double vehicleKg;
  final double energyKg;
  final double generatorKg;
  final double lpgKg;
  final double paperKg;
  final double paperDeptKg;
  final double paperStudentBaselineKg;
  final double solarOffsetKg;
  final double treeSinkKg;
  final double wasteOffsetKg;
  final bool includeStudentPaperBaseline;
  final double perCapitaKg;
  final double perSqmKg;
  final List<MonthlyEmissionPoint> monthlySeries;
  final String factorVersion;
  final String calculationVersion;
  final String? calculatedBy;
  final DateTime? calculatedAt;

  const CalculationSnapshot({
    this.id,
    required this.institutionId,
    required this.reportingPeriodId,
    required this.scope1Kg,
    required this.scope2Kg,
    required this.scope3Kg,
    required this.grossEmissionsKg,
    required this.totalOffsetsKg,
    required this.netEmissionsKg,
    required this.vehicleKg,
    required this.energyKg,
    required this.generatorKg,
    required this.lpgKg,
    required this.paperKg,
    this.paperDeptKg = 0.0,
    this.paperStudentBaselineKg = 0.0,
    required this.solarOffsetKg,
    required this.treeSinkKg,
    required this.wasteOffsetKg,
    this.includeStudentPaperBaseline = true,
    this.perCapitaKg = 0.0,
    this.perSqmKg = 0.0,
    this.monthlySeries = const [],
    this.factorVersion = 'v1.0.0',
    this.calculationVersion = 'calc-v1.0.0',
    this.calculatedBy,
    this.calculatedAt,
  });

  factory CalculationSnapshot.fromJson(Map<String, dynamic> json) {
    final breakdown =
        (json['breakdown_json'] as Map<String, dynamic>?) ?? const {};
    final seriesRaw = (json['monthly_series_json'] as List<dynamic>?) ?? const [];

    return CalculationSnapshot(
      id: json['id'] as String?,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String,
      scope1Kg: (json['scope1_kg'] as num?)?.toDouble() ?? 0.0,
      scope2Kg: (json['scope2_kg'] as num?)?.toDouble() ?? 0.0,
      scope3Kg: (json['scope3_kg'] as num?)?.toDouble() ?? 0.0,
      grossEmissionsKg:
          (json['gross_emissions_kg'] as num?)?.toDouble() ?? 0.0,
      totalOffsetsKg: (json['total_offsets_kg'] as num?)?.toDouble() ?? 0.0,
      netEmissionsKg: (json['net_emissions_kg'] as num?)?.toDouble() ?? 0.0,
      vehicleKg: (json['vehicle_kg'] as num?)?.toDouble() ?? 0.0,
      energyKg: (json['energy_kg'] as num?)?.toDouble() ?? 0.0,
      generatorKg: (json['generator_kg'] as num?)?.toDouble() ?? 0.0,
      lpgKg: (json['lpg_kg'] as num?)?.toDouble() ?? 0.0,
      paperKg: (json['paper_kg'] as num?)?.toDouble() ?? 0.0,
      paperDeptKg: (breakdown['paper_dept_kg'] as num?)?.toDouble() ?? 0.0,
      paperStudentBaselineKg:
          (breakdown['paper_student_baseline_kg'] as num?)?.toDouble() ?? 0.0,
      solarOffsetKg: (json['solar_offset_kg'] as num?)?.toDouble() ?? 0.0,
      treeSinkKg: (json['tree_sink_kg'] as num?)?.toDouble() ?? 0.0,
      wasteOffsetKg: (json['waste_offset_kg'] as num?)?.toDouble() ?? 0.0,
      includeStudentPaperBaseline:
          (json['include_student_paper_baseline'] as bool?) ?? true,
      perCapitaKg: (json['per_capita_kg'] as num?)?.toDouble() ?? 0.0,
      perSqmKg: (json['per_sqm_kg'] as num?)?.toDouble() ?? 0.0,
      monthlySeries: seriesRaw
          .map((e) => MonthlyEmissionPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      factorVersion: (json['factor_version'] as String?) ?? 'v1.0.0',
      calculationVersion:
          (json['calculation_version'] as String?) ?? 'calc-v1.0.0',
      calculatedBy: json['calculated_by'] as String?,
      calculatedAt: json['calculated_at'] != null
          ? DateTime.tryParse(json['calculated_at'] as String)
          : null,
    );
  }

  double get scope1Tons => scope1Kg / 1000.0;
  double get scope2Tons => scope2Kg / 1000.0;
  double get scope3Tons => scope3Kg / 1000.0;
  double get grossTons => grossEmissionsKg / 1000.0;
  double get offsetsTons => totalOffsetsKg / 1000.0;

  /// Unfloored mathematical net footprint (negative means net carbon sink).
  double get netTons => netEmissionsKg / 1000.0;
  bool get isCarbonNegative => netEmissionsKg < 0.0;

  double get vehicleTons => vehicleKg / 1000.0;
  double get energyTons => energyKg / 1000.0;
  double get generatorTons => generatorKg / 1000.0;
  double get lpgTons => lpgKg / 1000.0;
  double get paperTons => paperKg / 1000.0;
  double get paperDeptTons => paperDeptKg / 1000.0;
  double get paperStudentBaselineTons => paperStudentBaselineKg / 1000.0;
  double get solarOffsetTons => solarOffsetKg / 1000.0;
  double get treeSinkTons => treeSinkKg / 1000.0;
  double get wasteOffsetTons => wasteOffsetKg / 1000.0;

  /// Intensity in tonnes CO2e per person (matches unfloored netTons / population).
  double get perCapitaTons => perCapitaKg / 1000.0;
}

