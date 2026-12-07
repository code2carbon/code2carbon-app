/// Supported permission modules matching `institution_member_permissions.module`.
class AppModule {
  AppModule._();

  static const String vehicles = 'vehicles';
  static const String energy = 'energy';
  static const String generators = 'generators';
  static const String lpg = 'lpg';
  static const String paper = 'paper';
  static const String solar = 'solar';
  static const String trees = 'trees';
  static const String waste = 'waste';
  static const String reports = 'reports';
  static const String attachments = 'attachments';
  static const String members = 'members';

  static const List<({String key, String label})> all = [
    (key: vehicles, label: 'Vehicles'),
    (key: energy, label: 'Electricity & Energy'),
    (key: generators, label: 'Diesel Generators'),
    (key: lpg, label: 'LPG Dining'),
    (key: paper, label: 'Paper Usage'),
    (key: solar, label: 'Solar PV Offsets'),
    (key: trees, label: 'Native Tree Sinks'),
    (key: waste, label: 'Waste Recycling'),
    (key: reports, label: 'Reports & PDF'),
    (key: attachments, label: 'Evidence Attachments'),
    (key: members, label: 'Team & Members'),
  ];

  static String labelFor(String moduleKey) {
    for (final m in all) {
      if (m.key == moduleKey) return m.label;
    }
    return moduleKey;
  }
}

/// Effective or override permissions for a single module.
class ModulePermission {
  final String module;
  final bool canView;
  final bool canCreate;
  final bool canUpdate;
  final bool canDelete;

  const ModulePermission({
    required this.module,
    this.canView = false,
    this.canCreate = false,
    this.canUpdate = false,
    this.canDelete = false,
  });

  factory ModulePermission.fromJson(Map<String, dynamic> json) {
    return ModulePermission(
      module: (json['module'] as String?) ?? '',
      canView: (json['can_view'] as bool?) ?? false,
      canCreate: (json['can_create'] as bool?) ?? false,
      canUpdate: (json['can_update'] as bool?) ?? false,
      canDelete: (json['can_delete'] as bool?) ?? false,
    );
  }

  ModulePermission copyWith({
    bool? canView,
    bool? canCreate,
    bool? canUpdate,
    bool? canDelete,
  }) {
    return ModulePermission(
      module: module,
      canView: canView ?? this.canView,
      canCreate: canCreate ?? this.canCreate,
      canUpdate: canUpdate ?? this.canUpdate,
      canDelete: canDelete ?? this.canDelete,
    );
  }

  Map<String, dynamic> toUpsertMap(String membershipId) {
    return {
      'membership_id': membershipId,
      'module': module,
      'can_view': canView,
      'can_create': canCreate,
      'can_update': canUpdate,
      'can_delete': canDelete,
    };
  }
}

/// Institution team member returned by `get_institution_members_details`.
class InstitutionMemberDetail {
  final String membershipId;
  final String institutionId;
  final String userId;
  final String role;
  final String status;
  final DateTime? joinedAt;
  final String? invitedBy;
  final String fullName;
  final String email;

  const InstitutionMemberDetail({
    required this.membershipId,
    required this.institutionId,
    required this.userId,
    required this.role,
    required this.status,
    this.joinedAt,
    this.invitedBy,
    required this.fullName,
    required this.email,
  });

  bool get isActive => status == 'active';
  bool get isOwner => role == 'owner';

  factory InstitutionMemberDetail.fromJson(Map<String, dynamic> json) {
    return InstitutionMemberDetail(
      membershipId: json['membership_id'] as String,
      institutionId: json['institution_id'] as String,
      userId: json['user_id'] as String,
      role: (json['role'] as String?) ?? 'viewer',
      status: (json['status'] as String?) ?? 'inactive',
      joinedAt: json['joined_at'] != null
          ? DateTime.tryParse(json['joined_at'] as String)
          : null,
      invitedBy: json['invited_by'] as String?,
      fullName: (json['full_name'] as String?) ?? 'Member',
      email: (json['email'] as String?) ?? '',
    );
  }
}

/// Staff invitation record (token_hash is never fetched or exposed to Flutter).
class StaffInvitation {
  final String id;
  final String institutionId;
  final String email;
  final String role;
  final String status;
  final DateTime expiresAt;
  final DateTime? acceptedAt;
  final DateTime? createdAt;

  const StaffInvitation({
    required this.id,
    required this.institutionId,
    required this.email,
    required this.role,
    required this.status,
    required this.expiresAt,
    this.acceptedAt,
    this.createdAt,
  });

  bool get isPending =>
      status == 'pending' && expiresAt.isAfter(DateTime.now());

  factory StaffInvitation.fromJson(Map<String, dynamic> json) {
    return StaffInvitation(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      email: (json['email'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'viewer',
      status: (json['status'] as String?) ?? 'pending',
      expiresAt: DateTime.parse(json['expires_at'] as String),
      acceptedAt: json['accepted_at'] != null
          ? DateTime.tryParse(json['accepted_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}

/// Lightweight notice for pending invitations addressed to the current user's email.
class PendingInviteNotice {
  final String id;
  final String institutionId;
  final String institutionName;
  final String role;
  final DateTime expiresAt;

  const PendingInviteNotice({
    required this.id,
    required this.institutionId,
    required this.institutionName,
    required this.role,
    required this.expiresAt,
  });

  factory PendingInviteNotice.fromJson(Map<String, dynamic> json) {
    return PendingInviteNotice(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      institutionName: (json['institution_name'] as String?) ?? 'Institution',
      role: (json['role'] as String?) ?? 'viewer',
      expiresAt: DateTime.parse(json['expires_at'] as String),
    );
  }
}

