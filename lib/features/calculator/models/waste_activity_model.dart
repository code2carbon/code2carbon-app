import '../../../core/constants/emission_factors.dart';
import '../services/activity_validators.dart';

/// Persisted waste recycling offset record mapped 1:1 to `public.waste_activities`.
class WasteActivity {
  final String id;
  final String institutionId;
  final String reportingPeriodId;
  final String createdBy;
  final String? updatedBy;
  final String materialKey;
  final double monthlyRecycledKg;
  final DateTime reportingMonth;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static List<String> get allowedMaterials =>
      EmissionFactors.wasteCoefficients.keys.toList();

  const WasteActivity({
    required this.id,
    required this.institutionId,
    required this.reportingPeriodId,
    required this.createdBy,
    this.updatedBy,
    this.materialKey = 'organic',
    required this.monthlyRecycledKg,
    required this.reportingMonth,
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  factory WasteActivity.fromJson(Map<String, dynamic> json) {
    final rawMaterial = (json['material_key'] as String?) ?? 'organic';
    final normalizedMaterial =
        EmissionFactors.wasteCoefficients.containsKey(rawMaterial)
            ? rawMaterial
            : 'organic';

    return WasteActivity(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String,
      createdBy: json['created_by'] as String,
      updatedBy: json['updated_by'] as String?,
      materialKey: normalizedMaterial,
      monthlyRecycledKg:
          (json['monthly_recycled_kg'] as num?)?.toDouble() ?? 0.0,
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

  static String labelForMaterial(String key) {
    if (key == 'ewaste') return 'E-Waste';
    if (key.isEmpty) return 'Material';
    return '${key[0].toUpperCase()}${key.substring(1)}';
  }

  String get displayMaterial => labelForMaterial(materialKey);
  String get categoryLabel => 'Circular Offset';
  double get factor => EmissionFactors.wasteCoefficients[materialKey] ?? 0.50;
  double get monthlyOffsetKg => monthlyRecycledKg * factor;
  double get monthlyOffsetTons => monthlyOffsetKg / 1000.0;
}

class WasteActivityInput {
  final String materialKey;
  final double monthlyRecycledKg;
  final DateTime reportingMonth;
  final String notes;

  const WasteActivityInput({
    this.materialKey = 'organic',
    required this.monthlyRecycledKg,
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
    final normalizedMaterial =
        EmissionFactors.wasteCoefficients.containsKey(materialKey)
            ? materialKey
            : 'organic';
    return {
      'material_key': normalizedMaterial,
      'monthly_recycled_kg': monthlyRecycledKg,
      'reporting_month': ActivityValidators.formatSqlDate(
        ActivityValidators.firstDayOfMonth(reportingMonth),
      ),
      'notes': notes.trim(),
    };
  }
}

