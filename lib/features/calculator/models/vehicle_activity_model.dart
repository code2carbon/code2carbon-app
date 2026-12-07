import '../../../core/constants/emission_factors.dart';
import '../services/activity_validators.dart';

/// Persisted vehicle activity record mapped 1:1 to `public.vehicle_activities`.
class VehicleActivity {
  final String id;
  final String institutionId;
  final String reportingPeriodId;
  final String createdBy;
  final String? updatedBy;
  final String vehicleType;
  final String fuelType;
  final String ownershipType;
  final int vehicleCount;
  final double distanceKmPerDay;
  final int operatingDaysPerMonth;
  final DateTime reportingMonth;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const VehicleActivity({
    required this.id,
    required this.institutionId,
    required this.reportingPeriodId,
    required this.createdBy,
    this.updatedBy,
    required this.vehicleType,
    required this.fuelType,
    required this.ownershipType,
    required this.vehicleCount,
    required this.distanceKmPerDay,
    required this.operatingDaysPerMonth,
    required this.reportingMonth,
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  factory VehicleActivity.fromJson(Map<String, dynamic> json) {
    return VehicleActivity(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String,
      createdBy: json['created_by'] as String,
      updatedBy: json['updated_by'] as String?,
      vehicleType: (json['vehicle_type'] as String?) ?? 'car',
      fuelType: (json['fuel_type'] as String?) ?? 'petrol',
      ownershipType: (json['ownership_type'] as String?) ?? 'institute-owned',
      vehicleCount: (json['vehicle_count'] as num?)?.toInt() ?? 0,
      distanceKmPerDay: (json['distance_km_per_day'] as num?)?.toDouble() ?? 0.0,
      operatingDaysPerMonth:
          (json['operating_days_per_month'] as num?)?.toInt() ?? 20,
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

  /// Centralized factor preview (display only; server calculation engine arrives in Phase 7).
  double get factor => EmissionFactors.vehicleFuelFactors[fuelType] ?? 2.314;

  String get scope {
    if (ownershipType == 'institute-owned') {
      return fuelType == 'electric' ? 'Scope 2' : 'Scope 1';
    }
    return 'Scope 3';
  }

  double get dailyKg =>
      vehicleCount * distanceKmPerDay * factor * EmissionFactors.vehicleDayFactor;

  double get monthlyKg => dailyKg * operatingDaysPerMonth;
  double get monthlyTons => monthlyKg / 1000.0;
}

/// Validated input DTO for creating or updating a vehicle activity record.
class VehicleActivityInput {
  final String vehicleType;
  final String fuelType;
  final String ownershipType;
  final int vehicleCount;
  final double distanceKmPerDay;
  final int operatingDaysPerMonth;
  final DateTime reportingMonth;
  final String notes;

  const VehicleActivityInput({
    required this.vehicleType,
    required this.fuelType,
    required this.ownershipType,
    required this.vehicleCount,
    required this.distanceKmPerDay,
    this.operatingDaysPerMonth = 20,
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
      'vehicle_type': vehicleType,
      'fuel_type': fuelType,
      'ownership_type': ownershipType,
      'vehicle_count': vehicleCount,
      'distance_km_per_day': distanceKmPerDay,
      'operating_days_per_month': operatingDaysPerMonth,
      'reporting_month': ActivityValidators.formatSqlDate(
        ActivityValidators.firstDayOfMonth(reportingMonth),
      ),
      'notes': notes.trim(),
    };
  }
}

