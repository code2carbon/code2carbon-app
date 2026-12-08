import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../calculator/models/calculation_snapshot_model.dart' as calc;
import '../../institutions/models/institution_model.dart';
import '../models/dashboard_data_model.dart';

/// Maps a Phase 7 `CalculationSnapshot` + workspace metadata to `DashboardDataModel`.
class DashboardMapper {
  const DashboardMapper._();

  static DashboardDataModel fromSnapshot({
    required calc.CalculationSnapshot snapshot,
    Institution? institution,
    ReportingPeriod? activePeriod,
    calc.CalculationSnapshot? previousSnapshot,
    String? previousPeriodLabel,
    bool isPersistedSnapshot = false,
  }) {
    final gross = snapshot.grossTons;
    final offsets = snapshot.offsetsTons;
    final net = snapshot.netTons;
    final s1 = snapshot.scope1Tons;
    final s2 = snapshot.scope2Tons;
    final s3 = snapshot.scope3Tons;

    final hasComparison = previousSnapshot != null &&
        (previousSnapshot.grossTons > 0 || previousSnapshot.scope1Tons > 0);

    double pctChange(double current, double previous) {
      if (previous <= 0) return 0.0;
      return ((current - previous) / previous) * 100.0;
    }

    final grossYoy = hasComparison
        ? pctChange(gross, previousSnapshot.grossTons)
        : 0.0;
    final s1Yoy = hasComparison
        ? pctChange(s1, previousSnapshot.scope1Tons)
        : 0.0;
    final s2Yoy = hasComparison
        ? pctChange(s2, previousSnapshot.scope2Tons)
        : 0.0;
    final s3Yoy = hasComparison
        ? pctChange(s3, previousSnapshot.scope3Tons)
        : 0.0;

    final monthFmt = DateFormat('MMM yy');
    final monthlyTrends = snapshot.monthlySeries
        .map(
          (pt) => MonthlyEmissionPoint(
            month: monthFmt.format(pt.month),
            emissionsTons: pt.grossTons,
          ),
        )
        .toList(growable: false);

    // Build ranked hotspot list across the 5 gross emission sources.
    final rawCategories = <({
      String name,
      String scope,
      Color color,
      IconData icon,
      double tons,
    })>[
      (
        name: 'Electricity & Grid Energy',
        scope: 'Scope 1 & 2',
        color: AppColors.scope2,
        icon: Icons.bolt_rounded,
        tons: snapshot.energyTons,
      ),
      (
        name: 'Campus Shuttle & Fleet',
        scope: 'Scope 1, 2 & 3',
        color: AppColors.scope1,
        icon: Icons.directions_bus_rounded,
        tons: snapshot.vehicleTons,
      ),
      (
        name: 'Diesel Backup Generators',
        scope: 'Scope 1',
        color: AppColors.scope1,
        icon: Icons.electrical_services_rounded,
        tons: snapshot.generatorTons,
      ),
      (
        name: 'Dining Hall & Mess LPG',
        scope: 'Scope 1',
        color: AppColors.scope1,
        icon: Icons.outdoor_grill_rounded,
        tons: snapshot.lpgTons,
      ),
      (
        name: 'Academic & Admin Paper',
        scope: 'Scope 3',
        color: AppColors.scope3,
        icon: Icons.menu_book_rounded,
        tons: snapshot.paperTons,
      ),
    ].where((c) => c.tons > 0).toList()
      ..sort((a, b) => b.tons.compareTo(a.tons));

    final categories = rawCategories
        .map(
          (c) => EmissionCategoryItem(
            name: c.name,
            scope: c.scope,
            scopeColor: c.color,
            icon: c.icon,
            tons: c.tons,
            percentage: gross > 0 ? (c.tons / gross) * 100.0 : 0.0,
          ),
        )
        .toList(growable: false);

    final auditStatus = isPersistedSnapshot
        ? 'Verified Snapshot'
        : ((gross > 0 || offsets > 0) ? 'Live Inventory' : 'Awaiting Logs');

    final esgGrade = _computeEsgGrade(
      grossTons: gross,
      offsetsTons: offsets,
      netTons: net,
      perCapitaTons: snapshot.perCapitaTons,
    );

    return DashboardDataModel(
      institutionName: institution?.name ?? 'Active Institution',
      periodLabel: activePeriod?.name ?? 'Active Period',
      auditStatus: auditStatus,
      isPersistedSnapshot: isPersistedSnapshot,
      hasComparison: hasComparison,
      comparisonLabel: hasComparison && previousPeriodLabel != null
          ? 'vs $previousPeriodLabel'
          : null,
      totalGrossTons: gross,
      totalNetTons: net,
      totalOffsetsTons: offsets,
      scope1Tons: s1,
      scope2Tons: s2,
      scope3Tons: s3,
      grossYoyPct: grossYoy,
      scope1YoyPct: s1Yoy,
      scope2YoyPct: s2Yoy,
      scope3YoyPct: s3Yoy,
      perCapitaTons: snapshot.perCapitaTons,
      perSqmKg: snapshot.perSqmKg,
      esgGrade: esgGrade,
      totalPopulation: institution?.totalPopulation ?? 0,
      builtUpAreaSqm: institution?.builtUpArea ?? 0.0,
      monthlyTrends: monthlyTrends,
      categories: categories,
    );
  }

  static String _computeEsgGrade({
    required double grossTons,
    required double offsetsTons,
    required double netTons,
    required double perCapitaTons,
  }) {
    if (grossTons <= 0 && offsetsTons <= 0) return 'Pending Data';
    if (netTons <= 0) return 'A+ · Net Zero / Sink';
    if (perCapitaTons > 0 && perCapitaTons <= 0.25) return 'A · Gold Standard';
    if (perCapitaTons > 0 && perCapitaTons <= 0.60) return 'B · Progressing';
    if (offsetsTons > 0) return 'B- · Active Offsets';
    return 'C · Baseline';
  }
}

