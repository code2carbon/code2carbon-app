import '../models/lpg_activity_model.dart';
import 'activity_repository_base.dart';

/// Repository for `public.lpg_activities` CRUD scoped to institution and period.
class LpgRepository {
  LpgRepository()
      : _base = ActivityRepositoryBase<LpgActivity>(
          tableName: 'lpg_activities',
          fromJson: LpgActivity.fromJson,
        );

  final ActivityRepositoryBase<LpgActivity> _base;

  static const String _columns =
      'id, institution_id, reporting_period_id, created_by, updated_by, '
      'location_key, custom_location, cylinder_count, cylinder_weight_kg, '
      'reporting_month, notes, created_at, updated_at';

  Future<List<LpgActivity>> fetchByPeriod({
    required String institutionId,
    required String reportingPeriodId,
  }) {
    return _base.fetchByPeriod(
      institutionId: institutionId,
      reportingPeriodId: reportingPeriodId,
      selectColumns: _columns,
    );
  }

  Future<LpgActivity> create({
    required String institutionId,
    required String reportingPeriodId,
    required String userId,
    required LpgActivityInput input,
  }) {
    return _base.insertRecord(
      payload: input.toInsertPayload(
        institutionId: institutionId,
        reportingPeriodId: reportingPeriodId,
        userId: userId,
      ),
      selectColumns: _columns,
    );
  }

  Future<LpgActivity> update({
    required String id,
    required String institutionId,
    required LpgActivityInput input,
  }) {
    return _base.updateRecord(
      id: id,
      institutionId: institutionId,
      payload: input.toUpdatePayload(),
      selectColumns: _columns,
    );
  }

  Future<void> delete({
    required String id,
    required String institutionId,
  }) {
    return _base.deleteRecord(id: id, institutionId: institutionId);
  }
}

