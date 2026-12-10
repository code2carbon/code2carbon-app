import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import '../../../core/services/supabase_service.dart';
import '../models/auth_user.dart';
import '../repositories/auth_repository.dart';
import '../services/auth_service.dart';

/// Reactive authentication state provider using ChangeNotifier.
/// Restores persisted Supabase sessions and listens to auth state changes.
class AuthProvider extends ChangeNotifier {
  static final AuthProvider _instance = AuthProvider._internal();
  factory AuthProvider() => _instance;

  AuthProvider._internal({
    AuthRepository? repository,
    AuthService? service,
  })  : _repository = repository ?? AuthRepository(),
        _service = service ?? AuthService();

  final AuthRepository _repository;
  final AuthService _service;

  AuthUser _currentUser = AuthUser.guest;
  bool _isInitialized = false;
  bool _isLoading = false;
  bool _pendingPasswordRecovery = false;
  String? _errorMessage;
  String? _recoveryLinkError;
  StreamSubscription<AuthState>? _authSub;

  AuthUser get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser.isAuthenticated;
  bool get isLoading => _isLoading;
  bool get pendingPasswordRecovery => _pendingPasswordRecovery;
  String? get errorMessage => _errorMessage;
  String? get recoveryLinkError => _recoveryLinkError;

  Future<void> init() async {
    await _service.clearLegacySimulatedAuthData();
    _detectRecoveryUrlError();

    if (!SupabaseService.isInitialized) {
      await SupabaseService.initialize();
    }
    if (!SupabaseService.isInitialized) {
      _isInitialized = true;
      return;
    }

    try {
      if (!_isInitialized) {
        _authSub ??= _repository.onAuthStateChange.listen(
          _handleAuthStateChange,
          onError: (Object error, StackTrace _) {
            debugPrint('Auth state stream notice: $error');
          },
        );
        _isInitialized = true;
      }

      final restored = await _service.restoreSessionUser();
      _currentUser = restored ?? AuthUser.guest;
      notifyListeners();
    } catch (e) {
      _isInitialized = true;
      debugPrint('Session restore notice: $e');
    }
  }

  void _detectRecoveryUrlError() {
    if (!kIsWeb) return;
    final params = <String, String>{...Uri.base.queryParameters};
    if (Uri.base.fragment.contains('error')) {
      try {
        params.addAll(Uri.splitQueryString(Uri.base.fragment));
      } catch (_) {}
    }
    final errorCode = params['error_code'];
    final errorDesc = params['error_description'];
    if (errorCode == 'otp_expired' ||
        (errorDesc != null && errorDesc.toLowerCase().contains('expired'))) {
      _recoveryLinkError =
          'Your password reset link is invalid or has expired (or was already opened by an email security scanner). Please request a new reset email.';
    } else if (params['error'] != null && errorDesc != null) {
      _recoveryLinkError = errorDesc.replaceAll('+', ' ');
    }
  }

  void clearRecoveryLinkError() {
    if (_recoveryLinkError != null) {
      _recoveryLinkError = null;
      notifyListeners();
    }
  }

  void clearPendingPasswordRecovery() {
    if (_pendingPasswordRecovery) {
      _pendingPasswordRecovery = false;
      notifyListeners();
    }
  }

  Future<void> _handleAuthStateChange(AuthState state) async {
    final event = state.event;
    final sessionUser = state.session?.user;

    if (event == AuthChangeEvent.signedOut || sessionUser == null) {
      if (_currentUser.isAuthenticated || _pendingPasswordRecovery) {
        _currentUser = AuthUser.guest;
        _pendingPasswordRecovery = false;
        notifyListeners();
      }
      return;
    }

    if (event == AuthChangeEvent.passwordRecovery) {
      _pendingPasswordRecovery = true;
      try {
        _currentUser = await _service.loadUserFromSupabase(sessionUser);
      } catch (e) {
        debugPrint('Password recovery load notice: $e');
      }
      notifyListeners();
      return;
    }

    if (event == AuthChangeEvent.signedIn ||
        event == AuthChangeEvent.tokenRefreshed ||
        event == AuthChangeEvent.userUpdated ||
        event == AuthChangeEvent.initialSession) {
      try {
        final loaded = await _service.loadUserFromSupabase(sessionUser);
        _currentUser = loaded;
        notifyListeners();
      } catch (e) {
        debugPrint('Auth state listener notice: $e');
      }
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    final result = await _service.signIn(email: email, password: password);
    if (result.success && result.user != null) {
      _currentUser = result.user!;
    } else if (!result.success) {
      _errorMessage = result.message;
    }

    _setLoading(false);
    return result;
  }

  Future<AuthResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    final result = await _service.signUp(
      fullName: fullName,
      email: email,
      password: password,
    );
    if (result.success && result.user != null) {
      _currentUser = result.user!;
    } else if (!result.success) {
      _errorMessage = result.message;
    }

    _setLoading(false);
    return result;
  }

  Future<AuthResult> resetPassword(String email) async {
    _setLoading(true);
    _errorMessage = null;

    final result = await _service.resetPassword(email);
    if (!result.success) {
      _errorMessage = result.message;
    }

    _setLoading(false);
    return result;
  }

  Future<AuthResult> verifyRecoveryOtpAndUpdatePassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    final result = await _service.verifyRecoveryOtpAndUpdatePassword(
      email: email,
      token: token,
      newPassword: newPassword,
    );
    if (result.success && result.user != null) {
      _currentUser = result.user!;
      _pendingPasswordRecovery = false;
    } else if (!result.success) {
      _errorMessage = result.message;
    }

    _setLoading(false);
    return result;
  }

  Future<AuthResult> updatePassword(String newPassword) async {
    _setLoading(true);
    _errorMessage = null;

    final result = await _service.updatePassword(newPassword);
    if (result.success) {
      if (result.user != null) {
        _currentUser = result.user!;
      }
      _pendingPasswordRecovery = false;
    } else {
      _errorMessage = result.message;
    }

    _setLoading(false);
    return result;
  }

  Future<void> signOut() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      await _service.signOut();
      _currentUser = AuthUser.guest;
    } catch (e) {
      _errorMessage = AuthService.mapErrorMessage(e);
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}

