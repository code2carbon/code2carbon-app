import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/supabase_service.dart';

/// Reusable Supabase data-access base for institution & period-scoped activity tables.
class ActivityRepositoryBase<T> {
  final String tableName;
  final T Function(Map<String, dynamic> json) fromJson;

  const ActivityRepositoryBase({
    required this.tableName,
    required this.fromJson,
  });

  SupabaseClient get client {
    final c = SupabaseService.clientOrNull;
    if (c == null) {
      throw const AppException(
        'Supabase is not initialized. Check your connection configuration.',
      );
    }
    return c;
  }

  Future<List<T>> fetchByPeriod({
    required String institutionId,
    required String reportingPeriodId,
    String selectColumns = '*',
    String orderBy = 'reporting_month',
    bool ascending = false,
  }) async {
    final rows = await client
        .from(tableName)
        .select(selectColumns)
        .eq('institution_id', institutionId)
        .eq('reporting_period_id', reportingPeriodId)
        .order(orderBy, ascending: ascending)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .map((row) => fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<T> insertRecord({
    required Map<String, dynamic> payload,
    String selectColumns = '*',
  }) async {
    final row = await client
        .from(tableName)
        .insert(payload)
        .select(selectColumns)
        .single();

    return fromJson(row);
  }

  Future<T> updateRecord({
    required String id,
    required String institutionId,
    required Map<String, dynamic> payload,
    String selectColumns = '*',
  }) async {
    final row = await client
        .from(tableName)
        .update(payload)
        .eq('id', id)
        .eq('institution_id', institutionId)
        .select(selectColumns)
        .single();

    return fromJson(row);
  }

  Future<void> deleteRecord({
    required String id,
    required String institutionId,
  }) async {
    await client
        .from(tableName)
        .delete()
        .eq('id', id)
        .eq('institution_id', institutionId);
  }

  static String mapErrorMessage(Object error) {
    if (error is AppException) return error.message;
    if (error is PostgrestException) {
      debugPrint(
        'Activity PostgrestException(code: ${error.code}, message: ${error.message})',
      );
      final msg = error.message.toLowerCase();
      if (msg.contains('row-level security') || error.code == '42501') {
        return 'You do not have permission for this activity action.';
      }
      if (msg.contains('closed reporting period')) {
        return 'This reporting period is closed and cannot be modified.';
      }
      if (msg.contains('outside reporting period')) {
        return 'Selected month falls outside the active reporting period.';
      }
      return error.message;
    }
    if (error is SocketException || error is TimeoutException) {
      return 'Network error. Please check your internet connection.';
    }
    return 'Unable to complete activity operation. Please try again.';
  }
}

