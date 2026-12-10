import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import '../../../core/errors/app_exception.dart';
import '../../../core/services/supabase_service.dart';
import '../models/auth_user.dart';
import '../repositories/auth_repository.dart';

/// Stateless authentication business logic, input validation, and error mapping.
class AuthService {
  final AuthRepository _repository;

  AuthService({AuthRepository? repository})
      : _repository = repository ?? AuthRepository();

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? validateFullName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your full name';
    }
    if (trimmed.length < 2) {
      return 'Full name must be at least 2 characters';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your institutional email';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }

  /// Removes legacy simulated SharedPreferences keys from pre-Phase 2 versions.
  Future<void> clearLegacySimulatedAuthData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_user_email');
      await prefs.remove('auth_user_name');
      await prefs.remove('auth_user_institution');
    } catch (e) {
      debugPrint('Legacy auth cleanup notice: $e');
    }
  }

  Future<AuthUser?> restoreSessionUser() async {
    if (!SupabaseService.isInitialized) return null;
    final session = _repository.currentSession;
    final user = session?.user ?? _repository.currentSupabaseUser;
    if (user == null) return null;

    return _loadAuthUser(user);
  }

  Future<AuthUser> loadUserFromSupabase(User user) => _loadAuthUser(user);

  Future<AuthUser> _loadAuthUser(User user) async {
    final email = user.email ?? '';
    final metadataName = (user.userMetadata?['full_name'] as String?) ?? '';
    final fallbackName = metadataName.trim().isNotEmpty
        ? metadataName.trim()
        : (email.contains('@') ? email.split('@').first : 'Assessor');

    Map<String, dynamic>? profile;
    try {
      profile = await _repository.fetchOrEnsureProfile(
        userId: user.id,
        fullName: fallbackName,
      );
    } catch (e) {
      debugPrint('Profile fetch notice: $e');
    }

    return AuthUser.fromProfileRow(
      id: user.id,
      email: email,
      profile: profile,
      fallbackName: fallbackName,
    );
  }

  Future<AuthResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final nameErr = validateFullName(fullName);
    if (nameErr != null) return AuthResult.failure(nameErr);
    final emailErr = validateEmail(email);
    if (emailErr != null) return AuthResult.failure(emailErr);
    final passErr = validatePassword(password);
    if (passErr != null) return AuthResult.failure(passErr);

    try {
      if (!SupabaseService.isInitialized) {
        await SupabaseService.initialize();
      }
      final response = await _repository.signUpWithEmail(
        email: email.trim().toLowerCase(),
        password: password,
        fullName: fullName.trim(),
      );

      final user = response.user;
      if (user == null) {
        return AuthResult.failure(
          'Registration could not be completed. Please try again.',
        );
      }

      if (response.session == null) {
        return AuthResult.ok(
          needsEmailConfirmation: true,
          message:
              'Account created! Please check ${email.trim()} to confirm your email before signing in.',
        );
      }

      final authUser = await _loadAuthUser(user);
      return AuthResult.ok(
        user: authUser,
        message: 'Account created! Welcome, ${authUser.fullName}.',
      );
    } catch (e) {
      return AuthResult.failure(mapErrorMessage(e));
    }
  }

  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    final emailErr = validateEmail(email);
    if (emailErr != null) return AuthResult.failure(emailErr);
    final passErr = validatePassword(password);
    if (passErr != null) return AuthResult.failure(passErr);

    try {
      if (!SupabaseService.isInitialized) {
        await SupabaseService.initialize();
      }
      final response = await _repository.signInWithEmail(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final user = response.user;
      if (user == null || response.session == null) {
        return AuthResult.failure('Unable to sign in. Please try again.');
      }

      final authUser = await _loadAuthUser(user);
      return AuthResult.ok(
        user: authUser,
        message: 'Welcome back, ${authUser.fullName}!',
      );
    } catch (e) {
      return AuthResult.failure(mapErrorMessage(e));
    }
  }

  Future<AuthResult> resetPassword(String email) async {
    final emailErr = validateEmail(email);
    if (emailErr != null) return AuthResult.failure(emailErr);

    try {
      if (!SupabaseService.isInitialized) {
        await SupabaseService.initialize();
      }
      final redirectTo = kIsWeb ? Uri.base.origin : null;
      await _repository.resetPasswordForEmail(
        email.trim().toLowerCase(),
        redirectTo: redirectTo,
      );
      return AuthResult.ok(
        message:
            'If an account exists for ${email.trim()}, a password reset email has been sent.',
      );
    } catch (e) {
      return AuthResult.failure(mapErrorMessage(e));
    }
  }

  Future<AuthResult> verifyRecoveryOtpAndUpdatePassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    final emailErr = validateEmail(email);
    if (emailErr != null) return AuthResult.failure(emailErr);
    if (token.trim().length < 6) {
      return AuthResult.failure('Enter the recovery code from your email.');
    }
    final passErr = validatePassword(newPassword);
    if (passErr != null) return AuthResult.failure(passErr);

    try {
      if (!SupabaseService.isInitialized) {
        await SupabaseService.initialize();
      }
      final response = await _repository.verifyRecoveryOtp(
        email: email.trim().toLowerCase(),
        token: token.trim(),
      );
      if (response.session == null) {
        return AuthResult.failure(
          'Recovery verification failed. Please request a new reset email.',
        );
      }

      await _repository.updatePassword(newPassword);
      final user = response.user ?? _repository.currentSupabaseUser;
      final authUser = user != null ? await _loadAuthUser(user) : null;
      return AuthResult.ok(
        user: authUser,
        message: 'Password updated successfully!',
      );
    } catch (e) {
      return AuthResult.failure(mapErrorMessage(e));
    }
  }

  Future<AuthResult> updatePassword(String newPassword) async {
    final passErr = validatePassword(newPassword);
    if (passErr != null) return AuthResult.failure(passErr);

    try {
      final response = await _repository.updatePassword(newPassword);
      final user = response.user ?? _repository.currentSupabaseUser;
      final authUser = user != null ? await _loadAuthUser(user) : null;
      return AuthResult.ok(
        user: authUser,
        message: 'Your password has been updated successfully.',
      );
    } catch (e) {
      return AuthResult.failure(mapErrorMessage(e));
    }
  }

  Future<void> signOut() async {
    if (!SupabaseService.isInitialized) return;
    await _repository.signOut();
  }

  static String mapErrorMessage(Object error) {
    if (error is AppException) {
      return error.message;
    }
    if (error is AuthRetryableFetchException) {
      return 'Network error. Please check your internet connection.';
    }
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials')) {
        return 'Invalid email or password. Please check your credentials.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Please confirm your email address before signing in.';
      }
      if (msg.contains('user already registered') ||
          msg.contains('already been registered')) {
        return 'An account with this email already exists. Please sign in.';
      }
      if (msg.contains('expired') ||
          msg.contains('otp_expired') ||
          msg.contains('token has expired') ||
          error.code == 'otp_expired') {
        return 'This reset link or code is invalid or has expired. Please request a new one.';
      }
      if (msg.contains('rate limit') || error.statusCode == '429') {
        return 'Too many requests. Please wait a moment before trying again.';
      }
      return error.message;
    }
    if (error is PlatformException) {
      final msg = error.message?.trim();
      return msg != null && msg.isNotEmpty
          ? 'Device service error ($msg).'
          : 'Device service error (${error.code}). Please try again.';
    }
    final raw = error.toString().toLowerCase();
    if (error is SocketException ||
        error is TimeoutException ||
        error is HandshakeException ||
        error is TlsException ||
        error is HttpException ||
        raw.contains('socketexception') ||
        raw.contains('clientexception') ||
        raw.contains('handshake') ||
        raw.contains('certificate') ||
        raw.contains('failed host lookup') ||
        raw.contains('network is unreachable') ||
        raw.contains('connection closed') ||
        raw.contains('connection terminated') ||
        raw.contains('timed out') ||
        raw.contains('connection refused')) {
      return 'Network error. Please check your internet connection.';
    }
    final detail = error.toString().trim();
    final shortDetail = detail.length > 140
        ? '${detail.substring(0, 140)}...'
        : detail;
    if (shortDetail.isNotEmpty) {
      return 'Authentication failed (${error.runtimeType}): $shortDetail';
    }
    return 'Authentication failed. Please try again.';
  }
}
