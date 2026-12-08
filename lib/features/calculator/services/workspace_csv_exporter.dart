import 'package:intl/intl.dart';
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

/// Builds complete, properly escaped CSV audit ledgers from persisted Supabase
/// workspace records and verified `CalculationSnapshot` data.
class WorkspaceCsvExporter {
  WorkspaceCsvExporter._();

  static String _escape(String value) {
    final cleaned = value.replaceAll('\r', ' ').replaceAll('\n', ' ');
    if (cleaned.contains(',') || cleaned.contains('"')) {
      return '"${cleaned.replaceAll('"', '""')}"';
    }
    return cleaned;
  }

  static String generateCsv({
    required Institution institution,
    required ReportingPeriod period,
    required CalculationSnapshot snapshot,
    List<VehicleActivity> vehicles = const [],
    List<EnergyActivity> energy = const [],
    List<GeneratorActivity> generators = const [],
    List<LpgActivity> lpg = const [],
    List<PaperActivity> paper = const [],
    List<SolarActivity> solar = const [],
    List<TreeActivity> trees = const [],
    List<WasteActivity> waste = const [],
  }) {
    final monthFmt = DateFormat('yyyy-MM');
    final buf = StringBuffer();

    buf.writeln('CarbonTrack Institutional Carbon Assessment Ledger');
    buf.writeln('Institution,${_escape(institution.name)}');
    buf.writeln('Reporting Period,${_escape(period.name)} (${period.status})');
    buf.writeln(
      'Period Dates,${period.startDate.toIso8601String().split('T').first} to ${period.endDate.toIso8601String().split('T').first}',
    );
    buf.writeln(
      'Population,${institution.totalPopulation ?? 0},Built Area (m2),${(institution.builtUpArea ?? 0).toStringAsFixed(0)}',
    );
    buf.writeln(
      'Factor Version,${_escape(snapshot.factorVersion)},Calc Version,${_escape(snapshot.calculationVersion)}',
    );
    buf.writeln();

    buf.writeln('Summary Metric,Value,Unit');
    buf.writeln('Scope 1 Direct,${snapshot.scope1Tons.toStringAsFixed(4)},tCO2e');
    buf.writeln('Scope 2 Electricity,${snapshot.scope2Tons.toStringAsFixed(4)},tCO2e');
    buf.writeln('Scope 3 Indirect,${snapshot.scope3Tons.toStringAsFixed(4)},tCO2e');
    buf.writeln('Gross Emissions,${snapshot.grossTons.toStringAsFixed(4)},tCO2e');
    buf.writeln('Clean Offsets,-${snapshot.offsetsTons.toStringAsFixed(4)},tCO2e');
    buf.writeln('Net Carbon Footprint,${snapshot.netTons.toStringAsFixed(4)},tCO2e');
    buf.writeln('Per-Capita Intensity,${snapshot.perCapitaTons.toStringAsFixed(4)},tCO2e/person');
    buf.writeln('Spatial Intensity,${snapshot.perSqmKg.toStringAsFixed(3)},kgCO2e/m2');
    buf.writeln();

    buf.writeln('Category,Month,Description,Quantity,Unit,Scope / Class,Impact (tCO2e)');

    for (final v in vehicles) {
      buf.writeln([
        'Vehicle',
        monthFmt.format(v.reportingMonth),
        _escape('${v.vehicleType.toUpperCase()} (${v.fuelType}) - ${v.ownershipType}'),
        '${v.vehicleCount} x ${v.distanceKmPerDay.toStringAsFixed(0)}km x ${v.operatingDaysPerMonth}d',
        'fleet-month',
        _escape(v.scope),
        v.monthlyTons.toStringAsFixed(4),
      ].join(','));
    }

    for (final e in energy) {
      buf.writeln([
        'Energy',
        monthFmt.format(e.reportingMonth),
        _escape('${e.meterNumber} (${e.energySource})'),
        e.monthlyConsumptionKwh.toStringAsFixed(1),
        'kWh',
        _escape(e.scope),
        e.monthlyTons.toStringAsFixed(4),
      ].join(','));
    }

    for (final g in generators) {
      buf.writeln([
        'Generator',
        monthFmt.format(g.reportingMonth),
        _escape('${g.generatorType} (${g.fuelType})'),
        g.monthlyFuelConsumptionLitres.toStringAsFixed(1),
        'Litres',
        'Scope 1',
        g.monthlyTons.toStringAsFixed(4),
      ].join(','));
    }

    for (final l in lpg) {
      buf.writeln([
        'LPG',
        monthFmt.format(l.reportingMonth),
        _escape(l.displayLocation),
        l.totalLpgKg.toStringAsFixed(1),
        'kg LPG',
        'Scope 1',
        l.monthlyTons.toStringAsFixed(4),
      ].join(','));
    }

    if (snapshot.includeStudentPaperBaseline &&
        (institution.studentCount ?? 0) > 0) {
      buf.writeln([
        'Paper Baseline',
        '-',
        'Student Paper Headcount Baseline',
        '${institution.studentCount}',
        'students',
        'Scope 3',
        snapshot.paperStudentBaselineTons.toStringAsFixed(4),
      ].join(','));
    }

    for (final p in paper) {
      buf.writeln([
        'Paper Dept',
        monthFmt.format(p.reportingMonth),
        _escape(p.departmentName),
        p.totalKg.toStringAsFixed(1),
        'kg paper',
        'Scope 3',
        p.monthlyTons.toStringAsFixed(4),
      ].join(','));
    }

    for (final s in solar) {
      buf.writeln([
        'Solar Offset',
        monthFmt.format(s.reportingMonth),
        _escape('${s.arrayName} (${s.capacityKw.toStringAsFixed(1)} kW)'),
        s.monthlyGenerationKwh.toStringAsFixed(0),
        'kWh',
        'Clean Offset',
        '-${s.monthlyOffsetTons.toStringAsFixed(4)}',
      ].join(','));
    }

    for (final t in trees) {
      buf.writeln([
        'Tree Sink',
        '-',
        _escape(t.displaySpecies),
        '${t.treeCount}',
        'trees',
        'Carbon Sink',
        '-${t.annualOffsetTons.toStringAsFixed(4)}',
      ].join(','));
    }

    for (final w in waste) {
      buf.writeln([
        'Waste Offset',
        monthFmt.format(w.reportingMonth),
        _escape(w.displayMaterial),
        w.monthlyRecycledKg.toStringAsFixed(1),
        'kg recycled',
        'Recycling Offset',
        '-${w.monthlyOffsetTons.toStringAsFixed(4)}',
      ].join(','));
    }

    return buf.toString();
  }
}

