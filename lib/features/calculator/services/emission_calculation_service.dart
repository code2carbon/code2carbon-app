import '../../institutions/models/institution_model.dart';
import '../models/calculation_snapshot_model.dart';
import '../models/energy_activity_model.dart';
import '../models/generator_activity_model.dart';
import '../models/lpg_activity_model.dart';
import '../models/paper_activity_model.dart';
import '../models/solar_activity_model.dart';
import '../models/tree_activity_model.dart';
import '../models/vehicle_activity_model.dart';
import '../models/waste_activity_model.dart';

/// Deterministic client-side GHG inventory calculator matching PostgreSQL
/// `public.recompute_calculation_snapshot(...)` (factor v1.0.0 / calc-v1.0.0).
class EmissionCalculationService {
  const EmissionCalculationService._();

  static const String factorVersion = 'v1.0.0';
  static const String calculationVersion = 'calc-v1.0.0';

  static CalculationSnapshot calculate({
    required String institutionId,
    required String reportingPeriodId,
    Institution? institution,
    List<VehicleActivity> vehicles = const [],
    List<EnergyActivity> energy = const [],
    List<GeneratorActivity> generators = const [],
    List<LpgActivity> lpg = const [],
    List<PaperActivity> paper = const [],
    List<SolarActivity> solar = const [],
    List<TreeActivity> trees = const [],
    List<WasteActivity> waste = const [],
    bool includeStudentPaperBaseline = true,
  }) {
    double vehS1 = 0, vehS2 = 0, vehS3 = 0;
    final monthlyBuckets = <DateTime, _MonthlyAccumulator>{};

    _MonthlyAccumulator bucketFor(DateTime d) {
      final key = DateTime(d.year, d.month, 1);
      return monthlyBuckets.putIfAbsent(key, () => _MonthlyAccumulator(key));
    }

    // 1. Vehicles
    for (final v in vehicles) {
      final kg = v.monthlyKg;
      final b = bucketFor(v.reportingMonth);
      if (v.scope == 'Scope 1') {
        vehS1 += kg;
        b.s1 += kg;
      } else if (v.scope == 'Scope 2') {
        vehS2 += kg;
        b.s2 += kg;
      } else {
        vehS3 += kg;
        b.s3 += kg;
      }
    }
    final vehicleKg = vehS1 + vehS2 + vehS3;

    // 2. Energy (diesel generators excluded)
    double engS1 = 0, engS2 = 0;
    for (final e in energy) {
      final kg = e.monthlyKg;
      final b = bucketFor(e.reportingMonth);
      if (e.scope == 'Scope 1') {
        engS1 += kg;
        b.s1 += kg;
      } else if (e.scope == 'Scope 2') {
        engS2 += kg;
        b.s2 += kg;
      }
    }
    final energyKg = engS1 + engS2;

    // 3. Diesel / Backup Generators (Scope 1)
    double generatorKg = 0;
    for (final g in generators) {
      final kg = g.monthlyKg;
      generatorKg += kg;
      bucketFor(g.reportingMonth).s1 += kg;
    }

    // 4. LPG Dining & Kitchens (Single factor 2.988 kg CO2e/kg)
    double lpgKg = 0;
    for (final l in lpg) {
      final kg = l.monthlyKg;
      lpgKg += kg;
      bucketFor(l.reportingMonth).s1 += kg;
    }

    // 5. Paper (Departmental + optional Institutional Student Baseline)
    double paperDeptKg = 0;
    for (final p in paper) {
      final kg = p.monthlyKg;
      paperDeptKg += kg;
      bucketFor(p.reportingMonth).s3 += kg;
    }
    final studentCount = institution?.studentCount ?? 0;
    final paperStudentBaselineKg =
        (includeStudentPaperBaseline && studentCount > 0)
            ? PaperActivity.studentBaselineKgAnnual(studentCount) * 3.591
            : 0.0;
    final paperKg = paperDeptKg + paperStudentBaselineKg;

    // 6. Solar PV Offsets
    double solarOffsetKg = 0;
    for (final s in solar) {
      final kg = s.monthlyOffsetKg;
      solarOffsetKg += kg;
      bucketFor(s.reportingMonth).off += kg;
    }

    // 7. Native Trees (Period annual sequestration inventory)
    double treeSinkKg = 0;
    for (final t in trees) {
      treeSinkKg += t.annualOffsetKg;
    }

    // 8. Waste Recycling Offsets
    double wasteOffsetKg = 0;
    for (final w in waste) {
      final kg = w.monthlyOffsetKg;
      wasteOffsetKg += kg;
      bucketFor(w.reportingMonth).off += kg;
    }

    final scope1Kg = vehS1 + engS1 + generatorKg + lpgKg;
    final scope2Kg = vehS2 + engS2;
    final scope3Kg = vehS3 + paperKg;

    final grossEmissionsKg = scope1Kg + scope2Kg + scope3Kg;
    final totalOffsetsKg = solarOffsetKg + treeSinkKg + wasteOffsetKg;

    // Unfloored mathematical net footprint (can be negative when offsets > gross)
    final netEmissionsKg = grossEmissionsKg - totalOffsetsKg;

    final population = institution?.totalPopulation ?? 0;
    final builtUpArea = institution?.builtUpArea ?? 0.0;
    final perCapitaKg = population > 0 ? (netEmissionsKg / population) : 0.0;
    final perSqmKg = builtUpArea > 0 ? (netEmissionsKg / builtUpArea) : 0.0;

    final sortedMonths = monthlyBuckets.keys.toList()..sort();
    final monthlySeries = sortedMonths
        .map((m) => monthlyBuckets[m]!.toPoint())
        .toList(growable: false);

    return CalculationSnapshot(
      institutionId: institutionId,
      reportingPeriodId: reportingPeriodId,
      scope1Kg: scope1Kg,
      scope2Kg: scope2Kg,
      scope3Kg: scope3Kg,
      grossEmissionsKg: grossEmissionsKg,
      totalOffsetsKg: totalOffsetsKg,
      netEmissionsKg: netEmissionsKg,
      vehicleKg: vehicleKg,
      energyKg: energyKg,
      generatorKg: generatorKg,
      lpgKg: lpgKg,
      paperKg: paperKg,
      paperDeptKg: paperDeptKg,
      paperStudentBaselineKg: paperStudentBaselineKg,
      solarOffsetKg: solarOffsetKg,
      treeSinkKg: treeSinkKg,
      wasteOffsetKg: wasteOffsetKg,
      includeStudentPaperBaseline: includeStudentPaperBaseline,
      perCapitaKg: perCapitaKg,
      perSqmKg: perSqmKg,
      monthlySeries: monthlySeries,
      factorVersion: factorVersion,
      calculationVersion: calculationVersion,
    );
  }
}

class _MonthlyAccumulator {
  final DateTime month;
  double s1 = 0;
  double s2 = 0;
  double s3 = 0;
  double off = 0;

  _MonthlyAccumulator(this.month);

  MonthlyEmissionPoint toPoint() {
    final gross = s1 + s2 + s3;
    return MonthlyEmissionPoint(
      month: month,
      scope1Kg: s1,
      scope2Kg: s2,
      scope3Kg: s3,
      grossKg: gross,
      offsetKg: off,
      netKg: gross - off,
    );
  }
}

