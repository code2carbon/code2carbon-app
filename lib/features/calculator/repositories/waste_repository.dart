import '../models/waste_activity_model.dart';
import 'activity_repository_base.dart';

/// Repository for `public.waste_activities` CRUD scoped to institution and period.
class WasteRepository {
  WasteRepository()
      : _base = ActivityRepositoryBase<WasteActivity>(
          tableName: 'waste_activities',
          fromJson: WasteActivity.fromJson,
        );

  final ActivityRepositoryBase<WasteActivity> _base;

  static const String _columns =
      'id, institution_id, reporting_period_id, created_by, updated_by, '
      'material_key, monthly_recycled_kg, reporting_month, '
      'notes, created_at, updated_at';

  Future<List<WasteActivity>> fetchByPeriod({
    required String institutionId,
    required String reportingPeriodId,
  }) {
    return _base.fetchByPeriod(
      institutionId: institutionId,
      reportingPeriodId: reportingPeriodId,
      selectColumns: _columns,
    );
  }

  Future<WasteActivity> create({
    required String institutionId,
    required String reportingPeriodId,
    required String userId,
    required WasteActivityInput input,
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

  Future<WasteActivity> update({
    required String id,
    required String institutionId,
    required WasteActivityInput input,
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

