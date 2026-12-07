/// Authenticated user & profile representation backed by Supabase Auth + `profiles`.
class AuthUser {
  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final String? avatarUrl;
  final String institution;
  final bool isAuthenticated;

  const AuthUser({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone,
    this.avatarUrl,
    this.institution = 'No Institution Linked',
    this.isAuthenticated = true,
  });

  String get name => fullName;

  static const AuthUser guest = AuthUser(
    id: '',
    email: '',
    fullName: 'Guest Assessor',
    institution: 'Sign in to access workspace',
    isAuthenticated: false,
  );

  factory AuthUser.fromProfileRow({
    required String id,
    required String email,
    Map<String, dynamic>? profile,
    String? fallbackName,
  }) {
    final rawName = (profile?['full_name'] as String?)?.trim() ?? '';
    final resolvedName = rawName.isNotEmpty
        ? rawName
        : ((fallbackName != null && fallbackName.trim().isNotEmpty)
            ? fallbackName.trim()
            : (email.contains('@') ? email.split('@').first : 'Assessor'));

    return AuthUser(
      id: id,
      email: email,
      fullName: resolvedName,
      phone: profile?['phone'] as String?,
      avatarUrl: profile?['avatar_url'] as String?,
      institution: 'Authenticated Account',
      isAuthenticated: true,
    );
  }
}

/// Result returned by auth operations for clear UI state handling.
class AuthResult {
  final bool success;
  final bool needsEmailConfirmation;
  final String? message;
  final AuthUser? user;

  const AuthResult({
    required this.success,
    this.needsEmailConfirmation = false,
    this.message,
    this.user,
  });

  factory AuthResult.ok({
    AuthUser? user,
    String? message,
    bool needsEmailConfirmation = false,
  }) {
    return AuthResult(
      success: true,
      user: user,
      message: message,
      needsEmailConfirmation: needsEmailConfirmation,
    );
  }

  factory AuthResult.failure(String message) {
    return AuthResult(
      success: false,
      message: message,
    );
  }
}

