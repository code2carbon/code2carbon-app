import '../../../core/constants/emission_factors.dart';
import '../services/activity_validators.dart';

/// Persisted LPG dining/kitchen activity mapped 1:1 to `public.lpg_activities`.
class LpgActivity {
  final String id;
  final String institutionId;
  final String reportingPeriodId;
  final String createdBy;
  final String? updatedBy;
  final String locationKey;
  final String customLocation;
  final double cylinderCount;
  final double cylinderWeightKg;
  final DateTime reportingMonth;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static const List<String> allowedLocations = [
    'boys-hostel-mess',
    'girls-hostel-mess',
    'canteen',
    'faculty-dining',
    'other',
  ];

  const LpgActivity({
    required this.id,
    required this.institutionId,
    required this.reportingPeriodId,
    required this.createdBy,
    this.updatedBy,
    this.locationKey = 'canteen',
    this.customLocation = '',
    required this.cylinderCount,
    this.cylinderWeightKg = 19.0,
    required this.reportingMonth,
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  factory LpgActivity.fromJson(Map<String, dynamic> json) {
    final rawKey = (json['location_key'] as String?) ?? 'canteen';
    final normalizedKey =
        allowedLocations.contains(rawKey) ? rawKey : 'other';
    final rawCustom = (json['custom_location'] as String?) ?? '';

    return LpgActivity(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String,
      createdBy: json['created_by'] as String,
      updatedBy: json['updated_by'] as String?,
      locationKey: normalizedKey,
      customLocation: rawCustom.isNotEmpty
          ? rawCustom
          : (allowedLocations.contains(rawKey) ? '' : rawKey),
      cylinderCount: (json['cylinder_count'] as num?)?.toDouble() ?? 0.0,
      cylinderWeightKg:
          (json['cylinder_weight_kg'] as num?)?.toDouble() ?? 19.0,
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

  static String labelForKey(String key, {String customLocation = ''}) {
    switch (key) {
      case 'boys-hostel-mess':
        return 'Boys Hostel Mess';
      case 'girls-hostel-mess':
        return 'Girls Hostel Mess';
      case 'canteen':
        return 'Campus Central Cafeteria';
      case 'faculty-dining':
        return 'Faculty Club Dining';
      case 'other':
      default:
        return customLocation.trim().isNotEmpty
            ? customLocation.trim()
            : 'Custom Mess / Dining Location';
    }
  }

  String get displayLocation =>
      labelForKey(locationKey, customLocation: customLocation);

  String get scope => 'Scope 1';
  double get factor => EmissionFactors.lpgFactor; // 2.988 kg CO2e per kg LPG
  double get totalLpgKg => cylinderCount * cylinderWeightKg;

  /// Single-factor Scope 1 calculation: total kg LPG × 2.988 kg CO2e/kg.
  double get monthlyKg => totalLpgKg * factor;
  double get monthlyTons => monthlyKg / 1000.0;
}

class LpgActivityInput {
  final String locationKey;
  final String customLocation;
  final double cylinderCount;
  final double cylinderWeightKg;
  final DateTime reportingMonth;
  final String notes;

  const LpgActivityInput({
    this.locationKey = 'canteen',
    this.customLocation = '',
    required this.cylinderCount,
    this.cylinderWeightKg = 19.0,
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
    final normalizedKey = LpgActivity.allowedLocations.contains(locationKey)
        ? locationKey
        : 'other';
    return {
      'location_key': normalizedKey,
      'custom_location':
          normalizedKey == 'other' ? customLocation.trim() : '',
      'cylinder_count': cylinderCount,
      'cylinder_weight_kg': cylinderWeightKg,
      'reporting_month': ActivityValidators.formatSqlDate(
        ActivityValidators.firstDayOfMonth(reportingMonth),
      ),
      'notes': notes.trim(),
    };
  }
}

