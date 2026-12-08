import '../models/solar_activity_model.dart';
import 'activity_repository_base.dart';

/// Repository for `public.solar_activities` CRUD scoped to institution and period.
class SolarRepository {
  SolarRepository()
      : _base = ActivityRepositoryBase<SolarActivity>(
          tableName: 'solar_activities',
          fromJson: SolarActivity.fromJson,
        );

  final ActivityRepositoryBase<SolarActivity> _base;

  static const String _columns =
      'id, institution_id, reporting_period_id, created_by, updated_by, '
      'array_name, capacity_kw, monthly_generation_kwh, '
      'reporting_month, notes, created_at, updated_at';

  Future<List<SolarActivity>> fetchByPeriod({
    required String institutionId,
    required String reportingPeriodId,
  }) {
    return _base.fetchByPeriod(
      institutionId: institutionId,
      reportingPeriodId: reportingPeriodId,
      selectColumns: _columns,
    );
  }

  Future<SolarActivity> create({
    required String institutionId,
    required String reportingPeriodId,
    required String userId,
    required SolarActivityInput input,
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

  Future<SolarActivity> update({
    required String id,
    required String institutionId,
    required SolarActivityInput input,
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

