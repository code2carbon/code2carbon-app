import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/api_constants.dart';

/// Centralized, safe wrapper around the Supabase client.
/// Prevents uninitialized-instance crashes during widget tests or offline startup.
class SupabaseService {
  SupabaseService._();

  static bool _initialized = false;

  static bool get isInitialized {
    if (_initialized) return true;
    try {
      Supabase.instance;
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
        'Supabase has not been initialized. Ensure SupabaseService.initialize() succeeded.',
      );
    }
    return c;
  }

  static Future<void> initialize() async {
    if (!ApiConstants.isSupabaseConfigured) {
      debugPrint('Supabase initialization skipped: URL/key not configured.');
      return;
    }
    if (isInitialized) return;

    try {
      await Supabase.initialize(
        url: ApiConstants.supabaseUrl,
        publishableKey: ApiConstants.supabaseAnonKey,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Supabase initialization notice: $e');
    }
  }
}

