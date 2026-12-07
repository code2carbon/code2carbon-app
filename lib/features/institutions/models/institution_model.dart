/// Institutional workspace domain model mapped to `public.institutions`.
class Institution {
  final String id;
  final String name;
  final String institutionType;
  final String address;
  final String city;
  final String state;
  final String country;
  final String pincode;
  final String contactEmail;
  final String contactPhone;
  final String? website;
  final double? campusArea;
  final double? builtUpArea;
  final int? studentCount;
  final int? facultyCount;
  final int? totalPopulation;
  final String createdBy;
  final DateTime? createdAt;

  const Institution({
    required this.id,
    required this.name,
    this.institutionType = 'educational',
    this.address = '',
    this.city = '',
    this.state = '',
    this.country = 'India',
    this.pincode = '',
    this.contactEmail = '',
    this.contactPhone = '',
    this.website,
    this.campusArea,
    this.builtUpArea,
    this.studentCount,
    this.facultyCount,
    this.totalPopulation,
    required this.createdBy,
    this.createdAt,
  });

  factory Institution.fromJson(Map<String, dynamic> json) {
    return Institution(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      institutionType: (json['institution_type'] as String?) ?? 'educational',
      address: (json['address'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      state: (json['state'] as String?) ?? '',
      country: (json['country'] as String?) ?? 'India',
      pincode: (json['pincode'] as String?) ?? '',
      contactEmail: (json['contact_email'] as String?) ?? '',
      contactPhone: (json['contact_phone'] as String?) ?? '',
      website: json['website'] as String?,
      campusArea: (json['campus_area'] as num?)?.toDouble(),
      builtUpArea: (json['built_up_area'] as num?)?.toDouble(),
      studentCount: (json['student_count'] as num?)?.toInt(),
      facultyCount: (json['faculty_count'] as num?)?.toInt(),
      totalPopulation: (json['total_population'] as num?)?.toInt(),
      createdBy: (json['created_by'] as String?) ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  String get locationLabel {
    final parts = [city, state, country]
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return parts.isEmpty ? 'Location not specified' : parts.join(', ');
  }
}

/// Active membership linking the signed-in user to an institution (`public.institution_members`).
class InstitutionMembership {
  final String id;
  final String institutionId;
  final String userId;
  final String role; // owner, admin, editor, viewer
  final String status; // active, inactive
  final DateTime? joinedAt;
  final Institution? institution;

  const InstitutionMembership({
    required this.id,
    required this.institutionId,
    required this.userId,
    required this.role,
    required this.status,
    this.joinedAt,
    this.institution,
  });

  bool get isActive => status == 'active';
  bool get isOwner => role == 'owner';
  bool get isAdminOrOwner => role == 'owner' || role == 'admin';

  factory InstitutionMembership.fromJson(Map<String, dynamic> json) {
    final instData = json['institutions'];
    Institution? parsedInst;
    if (instData is Map<String, dynamic>) {
      parsedInst = Institution.fromJson(instData);
    }
    return InstitutionMembership(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      userId: json['user_id'] as String,
      role: (json['role'] as String?) ?? 'viewer',
      status: (json['status'] as String?) ?? 'inactive',
      joinedAt: json['joined_at'] != null
          ? DateTime.tryParse(json['joined_at'] as String)
          : null,
      institution: parsedInst,
    );
  }
}

/// Accounting period for an institution (`public.reporting_periods`).
class ReportingPeriod {
  final String id;
  final String institutionId;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final String status; // draft, active, closed
  final String createdBy;

  const ReportingPeriod({
    required this.id,
    required this.institutionId,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.createdBy,
  });

  factory ReportingPeriod.fromJson(Map<String, dynamic> json) {
    return ReportingPeriod(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      name: (json['name'] as String?) ?? '',
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      status: (json['status'] as String?) ?? 'active',
      createdBy: (json['created_by'] as String?) ?? '',
    );
  }
}

/// Input DTO for creating an institution and its initial reporting period.
class CreateInstitutionInput {
  final String name;
  final String institutionType;
  final String address;
  final String city;
  final String state;
  final String country;
  final String pincode;
  final String contactEmail;
  final String contactPhone;
  final String? website;
  final double? campusArea;
  final double? builtUpArea;
  final int? studentCount;
  final int? facultyCount;
  final int? totalPopulation;
  final String periodName;
  final DateTime periodStartDate;
  final DateTime periodEndDate;

  const CreateInstitutionInput({
    required this.name,
    this.institutionType = 'educational',
    this.address = '',
    this.city = '',
    this.state = '',
    this.country = 'India',
    this.pincode = '',
    this.contactEmail = '',
    this.contactPhone = '',
    this.website,
    this.campusArea,
    this.builtUpArea,
    this.studentCount,
    this.facultyCount,
    this.totalPopulation,
    required this.periodName,
    required this.periodStartDate,
    required this.periodEndDate,
  });
}

