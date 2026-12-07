import '../../../core/constants/emission_factors.dart';
import '../services/activity_validators.dart';

/// Persisted energy consumption record mapped 1:1 to `public.energy_activities`.
/// Diesel generators are explicitly excluded and tracked separately in `generator_activities`.
class EnergyActivity {
  final String id;
  final String institutionId;
  final String reportingPeriodId;
  final String createdBy;
  final String? updatedBy;
  final String energySource;
  final String meterNumber;
  final double monthlyConsumptionKwh;
  final DateTime reportingMonth;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static const List<String> allowedSources = [
    'purchased-grid',
    'coal-power',
    'natural-gas',
    'solar-power',
    'wind-power',
  ];

  const EnergyActivity({
    required this.id,
    required this.institutionId,
    required this.reportingPeriodId,
    required this.createdBy,
    this.updatedBy,
    required this.energySource,
    required this.meterNumber,
    required this.monthlyConsumptionKwh,
    required this.reportingMonth,
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  factory EnergyActivity.fromJson(Map<String, dynamic> json) {
    return EnergyActivity(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String,
      createdBy: json['created_by'] as String,
      updatedBy: json['updated_by'] as String?,
      energySource: (json['energy_source'] as String?) ?? 'purchased-grid',
      meterNumber: (json['meter_number'] as String?) ?? '',
      monthlyConsumptionKwh:
          (json['monthly_consumption_kwh'] as num?)?.toDouble() ?? 0.0,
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

  double get factor => EmissionFactors.energyCoefficients[energySource] ?? 0.792;

  String get scope {
    if (energySource == 'solar-power' || energySource == 'wind-power') {
      return 'Renewable (0)';
    }
    if (energySource == 'natural-gas') return 'Scope 1';
    return 'Scope 2';
  }

  double get monthlyKg => monthlyConsumptionKwh * factor;
  double get monthlyTons => monthlyKg / 1000.0;
}

/// Validated input DTO for creating or updating an energy activity record.
class EnergyActivityInput {
  final String energySource;
  final String meterNumber;
  final double monthlyConsumptionKwh;
  final DateTime reportingMonth;
  final String notes;

  const EnergyActivityInput({
    required this.energySource,
    required this.meterNumber,
    required this.monthlyConsumptionKwh,
    required this.reportingMonth,
    this.notes = '',
  });

  static String? validateSource(String source) {
    if (!EnergyActivity.allowedSources.contains(source)) {
      return 'Invalid energy source. Diesel generators must be logged in Generators.';
    }
    return null;
  }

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
      'energy_source': energySource,
      'meter_number': meterNumber.trim(),
      'monthly_consumption_kwh': monthlyConsumptionKwh,
      'reporting_month': ActivityValidators.formatSqlDate(
        ActivityValidators.firstDayOfMonth(reportingMonth),
      ),
      'notes': notes.trim(),
    };
  }
}

