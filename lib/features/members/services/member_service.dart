import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../models/member_models.dart';

/// Business rules, role permission defaults, validation, and error mapping for members.
class MemberService {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? validateInviteEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Staff email is required';
    if (!_emailRegex.hasMatch(trimmed)) return 'Enter a valid email address';
    return null;
  }

  static String? validateInviteToken(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Invitation token is required';
    if (trimmed.length < 16) return 'Enter the full invitation token';
    return null;
  }

  /// Allowed roles an inviter can assign based on their own role.
  static List<String> allowedInviteRolesFor(String? actorRole) {
    if (actorRole == 'owner') return const ['admin', 'editor', 'viewer'];
    if (actorRole == 'admin') return const ['editor', 'viewer'];
    return const [];
  }

  /// Mirrors the PostgreSQL `can_access_module` role defaults when no override exists.
  static ModulePermission defaultPermissionForRole(
    String role,
    String module,
  ) {
    if (role == 'owner' || role == 'admin') {
      return ModulePermission(
        module: module,
        canView: true,
        canCreate: true,
        canUpdate: true,
        canDelete: true,
      );
    }
    if (role == 'editor') {
      if (module == AppModule.members) {
        return ModulePermission(
          module: module,
          canView: true,
          canCreate: false,
          canUpdate: false,
          canDelete: false,
        );
      }
      return ModulePermission(
        module: module,
        canView: true,
        canCreate: true,
        canUpdate: true,
        canDelete: false,
      );
    }
    // viewer (or fallback)
    return ModulePermission(
      module: module,
      canView: true,
      canCreate: false,
      canUpdate: false,
      canDelete: false,
    );
  }

  /// Builds the full 11-module matrix combining role defaults and custom DB overrides.
  static List<ModulePermission> buildEffectiveMatrix({
    required String role,
    required List<ModulePermission> overrides,
  }) {
    final overrideByModule = {
      for (final o in overrides) o.module: o,
    };
    return AppModule.all.map((entry) {
      return overrideByModule[entry.key] ??
          defaultPermissionForRole(role, entry.key);
    }).toList();
  }

  static String mapErrorMessage(Object error) {
    if (error is AppException) return error.message;
    if (error is PostgrestException) {
      debugPrint(
        'Member PostgrestException(code: ${error.code}, message: ${error.message})',
      );
      final msg = error.message.toLowerCase();
      if (msg.contains('row-level security') || error.code == '42501') {
        return 'You do not have permission to perform this team action.';
      }
      if (msg.contains('at least one active owner')) {
        return 'An institution must always keep at least one active owner.';
      }
      return error.message;
    }
    if (error is SocketException || error is TimeoutException) {
      return 'Network error. Please check your internet connection.';
    }
    return 'Unable to complete team operation. Please try again.';
  }
}

