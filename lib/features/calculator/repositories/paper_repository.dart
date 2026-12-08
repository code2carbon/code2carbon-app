import '../models/paper_activity_model.dart';
import 'activity_repository_base.dart';

/// Repository for `public.paper_activities` CRUD scoped to institution and period.
class PaperRepository {
  PaperRepository()
      : _base = ActivityRepositoryBase<PaperActivity>(
          tableName: 'paper_activities',
          fromJson: PaperActivity.fromJson,
        );

  final ActivityRepositoryBase<PaperActivity> _base;

  static const String _columns =
      'id, institution_id, reporting_period_id, created_by, updated_by, '
      'department_name, ream_count, ream_weight_kg, '
      'reporting_month, notes, created_at, updated_at';

  Future<List<PaperActivity>> fetchByPeriod({
    required String institutionId,
    required String reportingPeriodId,
  }) {
    return _base.fetchByPeriod(
      institutionId: institutionId,
      reportingPeriodId: reportingPeriodId,
      selectColumns: _columns,
    );
  }

  Future<PaperActivity> create({
    required String institutionId,
    required String reportingPeriodId,
    required String userId,
    required PaperActivityInput input,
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

  Future<PaperActivity> update({
    required String id,
    required String institutionId,
    required PaperActivityInput input,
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

