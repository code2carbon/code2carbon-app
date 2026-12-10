import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Requests runtime Android storage/media access once on startup so users
/// get a clean native permission prompt and can grant Photo/Storage access in App Info.
class AndroidPermissionsService {
  AndroidPermissionsService._();

  static const MethodChannel _channel = MethodChannel(
    'com.example.code2carbon/permissions',
  );
  static const String _askedKey = 'android_storage_permission_requested_v1';
  static bool _sessionRequested = false;

  static Future<void> requestStartupPermissionsIfNeeded() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (_sessionRequested) return;
    _sessionRequested = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyAsked = prefs.getBool(_askedKey) ?? false;
      final hasPermission =
          await _channel.invokeMethod<bool>('hasStoragePermission') ?? false;
      if (hasPermission || alreadyAsked) return;

      await _channel.invokeMethod<bool>('requestStoragePermission');
      await prefs.setBool(_askedKey, true);
    } catch (e) {
      debugPrint('Permission request notice: $e');
    }
  }
}

