import '../models/tree_activity_model.dart';
import 'activity_repository_base.dart';

/// Repository for `public.tree_activities` CRUD scoped to institution and period.
class TreeRepository {
  TreeRepository()
      : _base = ActivityRepositoryBase<TreeActivity>(
          tableName: 'tree_activities',
          fromJson: TreeActivity.fromJson,
        );

  final ActivityRepositoryBase<TreeActivity> _base;

  static const String _columns =
      'id, institution_id, reporting_period_id, created_by, updated_by, '
      'species_key, custom_species_name, tree_count, '
      'custom_absorption_rate_kg, notes, created_at, updated_at';

  Future<List<TreeActivity>> fetchByPeriod({
    required String institutionId,
    required String reportingPeriodId,
  }) {
    return _base.fetchByPeriod(
      institutionId: institutionId,
      reportingPeriodId: reportingPeriodId,
      selectColumns: _columns,
      orderBy: 'species_key',
      ascending: true,
    );
  }

  Future<TreeActivity> create({
    required String institutionId,
    required String reportingPeriodId,
    required String userId,
    required TreeActivityInput input,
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

  Future<TreeActivity> update({
    required String id,
    required String institutionId,
    required TreeActivityInput input,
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

