import '../../../core/constants/emission_factors.dart';
import '../services/activity_validators.dart';

/// Persisted solar PV generation record mapped 1:1 to `public.solar_activities`.
class SolarActivity {
  final String id;
  final String institutionId;
  final String reportingPeriodId;
  final String createdBy;
  final String? updatedBy;
  final String arrayName;
  final double capacityKw;
  final double monthlyGenerationKwh;
  final DateTime reportingMonth;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SolarActivity({
    required this.id,
    required this.institutionId,
    required this.reportingPeriodId,
    required this.createdBy,
    this.updatedBy,
    required this.arrayName,
    required this.capacityKw,
    required this.monthlyGenerationKwh,
    required this.reportingMonth,
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  factory SolarActivity.fromJson(Map<String, dynamic> json) {
    return SolarActivity(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String,
      createdBy: json['created_by'] as String,
      updatedBy: json['updated_by'] as String?,
      arrayName: (json['array_name'] as String?) ?? 'Rooftop Solar Array',
      capacityKw: (json['capacity_kw'] as num?)?.toDouble() ?? 0.0,
      monthlyGenerationKwh:
          (json['monthly_generation_kwh'] as num?)?.toDouble() ?? 0.0,
      reportingMonth: DateTime.parse(json['reporting_month'] as String),
      notes: (json['notes'] as String?) ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  String get categoryLabel => 'Clean Offset';
  double get factor => EmissionFactors.solarOffsetFactor; // 0.792 kg/kWh
  double get monthlyOffsetKg => monthlyGenerationKwh * factor;
  double get monthlyOffsetTons => monthlyOffsetKg / 1000.0;
}

class SolarActivityInput {
  final String arrayName;
  final double capacityKw;
  final double monthlyGenerationKwh;
  final DateTime reportingMonth;
  final String notes;

  const SolarActivityInput({
    required this.arrayName,
    required this.capacityKw,
    required this.monthlyGenerationKwh,
    required this.reportingMonth,
    this.notes = '',
  });

  Map<String, dynamic> toInsertPayload({
    required String institutionId,
    required String reportingPeriodId,
    required String userId,
  }) {
    return {
      'institution_id': institutionId,
      'reporting_period_id': reportingPeriodId,
      'created_by': userId,
      'updated_by': userId,
      ...toUpdatePayload(),
    };
  }

  Map<String, dynamic> toUpdatePayload() {
    return {
      'array_name': arrayName.trim(),
      'capacity_kw': capacityKw,
      'monthly_generation_kwh': monthlyGenerationKwh,
      'reporting_month': ActivityValidators.formatSqlDate(
        ActivityValidators.firstDayOfMonth(reportingMonth),
      ),
      'notes': notes.trim(),
    };
  }
}

