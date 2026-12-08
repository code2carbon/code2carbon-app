import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/supabase_service.dart';
import '../models/calculation_snapshot_model.dart';
import 'activity_repository_base.dart';

/// Repository for `public.calculation_snapshots` & server-side recomputation RPC.
class CalculationSnapshotRepository {
  SupabaseClient get _client {
    final c = SupabaseService.clientOrNull;
    if (c == null) {
      throw const AppException(
        'Supabase is not initialized. Check your connection configuration.',
      );
    }
    return c;
  }

  Future<CalculationSnapshot?> fetchLatest({
    required String institutionId,
    required String reportingPeriodId,
  }) async {
    final row = await _client
        .from('calculation_snapshots')
        .select()
        .eq('institution_id', institutionId)
        .eq('reporting_period_id', reportingPeriodId)
        .maybeSingle();

    if (row == null) return null;
    return CalculationSnapshot.fromJson(row);
  }

  Future<CalculationSnapshot> recompute({
    required String institutionId,
    required String reportingPeriodId,
    bool includeStudentPaperBaseline = true,
  }) async {
    try {
      final result = await _client.rpc(
        'recompute_calculation_snapshot',
        params: {
          'p_institution_id': institutionId,
          'p_reporting_period_id': reportingPeriodId,
          'p_include_student_baseline': includeStudentPaperBaseline,
        },
      );
      return CalculationSnapshot.fromJson(result as Map<String, dynamic>);
    } catch (e) {
      throw AppException(ActivityRepositoryBase.mapErrorMessage(e));
    }
  }
}

