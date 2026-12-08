import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/supabase_service.dart';
import '../../calculator/models/calculation_snapshot_model.dart';
import '../../calculator/repositories/activity_repository_base.dart';

/// Reads `public.calculation_snapshots` for an institution across reporting periods.
class DashboardRepository {
  SupabaseClient get _client {
    final c = SupabaseService.clientOrNull;
    if (c == null) {
      throw const AppException(
        'Supabase is not initialized. Check your connection configuration.',
      );
    }
    return c;
  }

  /// Returns all saved snapshots for [institutionId] keyed by `reportingPeriodId`.
  Future<Map<String, CalculationSnapshot>> fetchSnapshotsByInstitution(
    String institutionId,
  ) async {
    try {
      final rows = await _client
          .from('calculation_snapshots')
          .select()
          .eq('institution_id', institutionId)
          .order('calculated_at', ascending: false);

      final result = <String, CalculationSnapshot>{};
      for (final raw in (rows as List<dynamic>)) {
        final snap =
            CalculationSnapshot.fromJson(raw as Map<String, dynamic>);
        result[snap.reportingPeriodId] = snap;
      }
      return result;
    } catch (e) {
      throw AppException(ActivityRepositoryBase.mapErrorMessage(e));
    }
  }
}

