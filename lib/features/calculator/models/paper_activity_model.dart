import '../../../core/constants/emission_factors.dart';
import '../services/activity_validators.dart';

/// Persisted departmental paper usage mapped 1:1 to `public.paper_activities`.
class PaperActivity {
  final String id;
  final String institutionId;
  final String reportingPeriodId;
  final String createdBy;
  final String? updatedBy;
  final String departmentName;
  final double reamCount;
  final double reamWeightKg;
  final DateTime reportingMonth;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PaperActivity({
    required this.id,
    required this.institutionId,
    required this.reportingPeriodId,
    required this.createdBy,
    this.updatedBy,
    required this.departmentName,
    required this.reamCount,
    this.reamWeightKg = 2.5,
    required this.reportingMonth,
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  factory PaperActivity.fromJson(Map<String, dynamic> json) {
    return PaperActivity(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String,
      createdBy: json['created_by'] as String,
      updatedBy: json['updated_by'] as String?,
      departmentName:
          (json['department_name'] as String?) ?? 'Administrative Block',
      reamCount: (json['ream_count'] as num?)?.toDouble() ?? 0.0,
      reamWeightKg: (json['ream_weight_kg'] as num?)?.toDouble() ?? 2.5,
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

  String get scope => 'Scope 3';
  double get factor => EmissionFactors.paperFactor; // 3.591 kg CO2e/kg
  double get totalKg => reamCount * reamWeightKg;
  double get monthlyKg => totalKg * factor;
  double get monthlyTons => monthlyKg / 1000.0;

  /// Institutional student headcount baseline (0.75 kg paper/student/year).
  static double studentBaselineKgAnnual(int studentCount) {
    if (studentCount <= 0) return 0.0;
    return studentCount * EmissionFactors.studentPaperFactor;
  }

  static double studentBaselineTonsAnnual(int studentCount) {
    return (studentBaselineKgAnnual(studentCount) *
            EmissionFactors.paperFactor) /
        1000.0;
  }
}

class PaperActivityInput {
  final String departmentName;
  final double reamCount;
  final double reamWeightKg;
  final DateTime reportingMonth;
  final String notes;

  const PaperActivityInput({
    required this.departmentName,
    required this.reamCount,
    this.reamWeightKg = 2.5,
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
      'department_name': departmentName.trim(),
      'ream_count': reamCount,
      'ream_weight_kg': reamWeightKg,
      'reporting_month': ActivityValidators.formatSqlDate(
        ActivityValidators.firstDayOfMonth(reportingMonth),
      ),
      'notes': notes.trim(),
    };
  }
}

