import '../models/vehicle_activity_model.dart';
import 'activity_repository_base.dart';

/// Repository for `public.vehicle_activities` CRUD scoped to institution and period.
class VehicleRepository {
  VehicleRepository()
      : _base = ActivityRepositoryBase<VehicleActivity>(
          tableName: 'vehicle_activities',
          fromJson: VehicleActivity.fromJson,
        );

  final ActivityRepositoryBase<VehicleActivity> _base;

  static const String _columns =
      'id, institution_id, reporting_period_id, created_by, updated_by, '
      'vehicle_type, fuel_type, ownership_type, vehicle_count, '
      'distance_km_per_day, operating_days_per_month, reporting_month, '
      'notes, created_at, updated_at';

  Future<List<VehicleActivity>> fetchByPeriod({
    required String institutionId,
    required String reportingPeriodId,
  }) {
    return _base.fetchByPeriod(
      institutionId: institutionId,
      reportingPeriodId: reportingPeriodId,
      selectColumns: _columns,
    );
  }

  Future<VehicleActivity> create({
    required String institutionId,
    required String reportingPeriodId,
    required String userId,
    required VehicleActivityInput input,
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

  Future<VehicleActivity> update({
    required String id,
    required String institutionId,
    required VehicleActivityInput input,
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

