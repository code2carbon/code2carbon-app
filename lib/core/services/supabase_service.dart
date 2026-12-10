import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/api_constants.dart';

/// Centralized, safe wrapper around the Supabase client.
/// Prevents uninitialized-instance crashes during widget tests or offline startup.
class SupabaseService {
  SupabaseService._();

  static bool _initialized = false;
  static bool _initFailed = false;
  static String? _lastInitError;

  static String? get lastInitError => _lastInitError;

  static bool get isInitialized {
    if (_initFailed) return false;
    if (_initialized) return true;
    try {
      final inst = Supabase.instance;
      if (!inst.isInitialized) return false;
      // Touch late `client` so release AOT builds (which strip `assert`
      // inside `Supabase.instance`) never report true before initialization.
      inst.client;
      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  static SupabaseClient? get clientOrNull =>
      isInitialized ? Supabase.instance.client : null;

  static SupabaseClient get client {
    final c = clientOrNull;
    if (c == null) {
      throw StateError(
        _lastInitError ??
            'Supabase has not been initialized. Ensure SupabaseService.initialize() succeeded.',
      );
    }
    return c;
  }

  static Future<void> initialize() async {
    if (!ApiConstants.isSupabaseConfigured) {
      _lastInitError = 'Supabase URL/key not configured.';
      debugPrint('Supabase initialization skipped: $_lastInitError');
      return;
    }
    if (isInitialized) return;

    _initFailed = false;
    _lastInitError = null;
    try {
      await Supabase.initialize(
        url: ApiConstants.supabaseUrl,
        publishableKey: ApiConstants.supabaseAnonKey,
      );
      _initialized = true;
      _initFailed = false;
    } catch (e) {
      _initialized = false;
      _initFailed = true;
      _lastInitError = e.toString();
      debugPrint('Supabase initialization notice: $e');
    }
  }
}
