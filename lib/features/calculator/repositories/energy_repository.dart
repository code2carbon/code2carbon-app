import '../models/energy_activity_model.dart';
import 'activity_repository_base.dart';

/// Repository for `public.energy_activities` CRUD scoped to institution and period.
class EnergyRepository {
  EnergyRepository()
      : _base = ActivityRepositoryBase<EnergyActivity>(
          tableName: 'energy_activities',
          fromJson: EnergyActivity.fromJson,
        );

  final ActivityRepositoryBase<EnergyActivity> _base;

  static const String _columns =
      'id, institution_id, reporting_period_id, created_by, updated_by, '
      'energy_source, meter_number, monthly_consumption_kwh, reporting_month, '
      'notes, created_at, updated_at';

  Future<List<EnergyActivity>> fetchByPeriod({
    required String institutionId,
    required String reportingPeriodId,
  }) {
    return _base.fetchByPeriod(
      institutionId: institutionId,
      reportingPeriodId: reportingPeriodId,
      selectColumns: _columns,
    );
  }

  Future<EnergyActivity> create({
    required String institutionId,
    required String reportingPeriodId,
    required String userId,
    required EnergyActivityInput input,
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

  Future<EnergyActivity> update({
    required String id,
    required String institutionId,
    required EnergyActivityInput input,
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

