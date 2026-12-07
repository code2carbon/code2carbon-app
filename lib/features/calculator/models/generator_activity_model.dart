import '../../../core/constants/emission_factors.dart';
import '../services/activity_validators.dart';

/// Persisted backup generator fuel record mapped 1:1 to `public.generator_activities`.
class GeneratorActivity {
  final String id;
  final String institutionId;
  final String reportingPeriodId;
  final String createdBy;
  final String? updatedBy;
  final String generatorType;
  final String fuelType;
  final double monthlyFuelConsumptionLitres;
  final DateTime reportingMonth;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static const List<String> allowedFuels = ['diesel', 'petrol', 'natural-gas'];

  const GeneratorActivity({
    required this.id,
    required this.institutionId,
    required this.reportingPeriodId,
    required this.createdBy,
    this.updatedBy,
    required this.generatorType,
    this.fuelType = 'diesel',
    required this.monthlyFuelConsumptionLitres,
    required this.reportingMonth,
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  factory GeneratorActivity.fromJson(Map<String, dynamic> json) {
    return GeneratorActivity(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String,
      createdBy: json['created_by'] as String,
      updatedBy: json['updated_by'] as String?,
      generatorType: (json['generator_type'] as String?) ?? 'Backup Generator',
      fuelType: (json['fuel_type'] as String?) ?? 'diesel',
      monthlyFuelConsumptionLitres:
          (json['monthly_fuel_consumption_litres'] as num?)?.toDouble() ?? 0.0,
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

  /// Generator-specific emission factor (Scope 1 direct combustion, never grid kWh).
  double get factor {
    if (fuelType == 'petrol') {
      return EmissionFactors.vehicleFuelFactors['petrol'] ?? 2.314;
    }
    if (fuelType == 'natural-gas') {
      return 2.02;
    }
    return EmissionFactors.dieselGeneratorFactor; // 2.684 kg CO2e/L
  }

  String get scope => 'Scope 1';
  double get monthlyKg => monthlyFuelConsumptionLitres * factor;
  double get monthlyTons => monthlyKg / 1000.0;
}

class GeneratorActivityInput {
  final String generatorType;
  final String fuelType;
  final double monthlyFuelConsumptionLitres;
  final DateTime reportingMonth;
  final String notes;

  const GeneratorActivityInput({
    required this.generatorType,
    this.fuelType = 'diesel',
    required this.monthlyFuelConsumptionLitres,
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
      'generator_type': generatorType.trim(),
      'fuel_type': fuelType,
      'monthly_fuel_consumption_litres': monthlyFuelConsumptionLitres,
      'reporting_month': ActivityValidators.formatSqlDate(
        ActivityValidators.firstDayOfMonth(reportingMonth),
      ),
      'notes': notes.trim(),
    };
  }
}

