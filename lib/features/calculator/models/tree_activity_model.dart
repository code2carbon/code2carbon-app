import '../../../core/constants/emission_factors.dart';

/// Persisted botanical tree sequestration record mapped 1:1 to `public.tree_activities`.
class TreeActivity {
  final String id;
  final String institutionId;
  final String reportingPeriodId;
  final String createdBy;
  final String? updatedBy;
  final String speciesKey;
  final String customSpeciesName;
  final int treeCount;
  final double? customAbsorptionRateKg;
  final String notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TreeActivity({
    required this.id,
    required this.institutionId,
    required this.reportingPeriodId,
    required this.createdBy,
    this.updatedBy,
    this.speciesKey = 'neem',
    this.customSpeciesName = '',
    required this.treeCount,
    this.customAbsorptionRateKg,
    this.notes = '',
    this.createdAt,
    this.updatedAt,
  });

  factory TreeActivity.fromJson(Map<String, dynamic> json) {
    return TreeActivity(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String,
      createdBy: json['created_by'] as String,
      updatedBy: json['updated_by'] as String?,
      speciesKey: (json['species_key'] as String?) ?? 'neem',
      customSpeciesName: (json['custom_species_name'] as String?) ?? '',
      treeCount: (json['tree_count'] as num?)?.toInt() ?? 0,
      customAbsorptionRateKg:
          (json['custom_absorption_rate_kg'] as num?)?.toDouble(),
      notes: (json['notes'] as String?) ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }

  static String titleForSpeciesKey(String key, {String customName = ''}) {
    if (key == 'other') {
      return customName.trim().isNotEmpty
          ? customName.trim()
          : 'Other / Custom Species';
    }
    return key
        .split('-')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  String get displaySpecies =>
      titleForSpeciesKey(speciesKey, customName: customSpeciesName);

  String get categoryLabel => 'Bio Sink';

  /// Annual sequestration rate (kg CO2 absorbed per tree per year).
  double get absorptionRateKg {
    if (speciesKey == 'other') {
      final custom = customAbsorptionRateKg;
      return (custom != null && custom > 0) ? custom : 25.0;
    }
    return EmissionFactors.nativeTrees[speciesKey] ??
        EmissionFactors.otherTrees[speciesKey] ??
        customAbsorptionRateKg ??
        25.0;
  }

  double get annualOffsetKg => treeCount * absorptionRateKg;
  double get annualOffsetTons => annualOffsetKg / 1000.0;
}

class TreeActivityInput {
  final String speciesKey;
  final String customSpeciesName;
  final int treeCount;
  final double? customAbsorptionRateKg;
  final String notes;

  const TreeActivityInput({
    this.speciesKey = 'neem',
    this.customSpeciesName = '',
    required this.treeCount,
    this.customAbsorptionRateKg,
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
    final normalizedKey = speciesKey.trim().toLowerCase();
    final isOther = normalizedKey == 'other';
    return {
      'species_key': normalizedKey,
      'custom_species_name': isOther ? customSpeciesName.trim() : '',
      'tree_count': treeCount,
      'custom_absorption_rate_kg':
          isOther ? (customAbsorptionRateKg ?? 25.0) : null,
      'notes': notes.trim(),
    };
  }
}

