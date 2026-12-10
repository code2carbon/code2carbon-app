import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/supabase_service.dart';

/// Repository handling direct Supabase Auth and `profiles` table operations.
class AuthRepository {
  SupabaseClient get _client {
    final client = SupabaseService.clientOrNull;
    if (client == null) {
      final initErr = SupabaseService.lastInitError;
      throw AppException(
        initErr != null && initErr.isNotEmpty
            ? 'Supabase is not initialized ($initErr). Check your connection configuration.'
            : 'Supabase is not initialized. Check your connection configuration.',
      );
    }
    return client;
  }

  Session? get currentSession => SupabaseService.clientOrNull?.auth.currentSession;

  User? get currentSupabaseUser => SupabaseService.clientOrNull?.auth.currentUser;

  Stream<AuthState> get onAuthStateChange {
    final client = SupabaseService.clientOrNull;
    if (client == null) return const Stream<AuthState>.empty();
    return client.auth.onAuthStateChange;
  }

  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
  }) {
    return _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName},
    );
  }

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<void> resetPasswordForEmail(
    String email, {
    String? redirectTo,
  }) async {
    await _client.auth.resetPasswordForEmail(
      email,
      redirectTo: redirectTo,
    );
  }

  Future<AuthResponse> verifyRecoveryOtp({
    required String email,
    required String token,
  }) {
    return _client.auth.verifyOTP(
      email: email,
      token: token,
      type: OtpType.recovery,
    );
  }

  Future<UserResponse> updatePassword(String newPassword) {
    return _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  /// Fetches the user's `profiles` row using `auth.users.id`.
  /// If missing (e.g. legacy user), ensures a row exists with `id = userId`.
  Future<Map<String, dynamic>?> fetchOrEnsureProfile({
    required String userId,
    required String fullName,
  }) async {
    final existing = await _client
        .from('profiles')
        .select('id, full_name, phone, avatar_url')
        .eq('id', userId)
        .maybeSingle();

    if (existing != null) {
      return existing;
    }

    final inserted = await _client
        .from('profiles')
        .upsert(
          {
            'id': userId,
            'full_name': fullName,
          },
          onConflict: 'id',
        )
        .select('id, full_name, phone, avatar_url')
        .maybeSingle();

    return inserted;
  }
}

