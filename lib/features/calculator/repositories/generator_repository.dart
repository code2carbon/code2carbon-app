import '../models/generator_activity_model.dart';
import 'activity_repository_base.dart';

/// Repository for `public.generator_activities` CRUD scoped to institution and period.
class GeneratorRepository {
  GeneratorRepository()
      : _base = ActivityRepositoryBase<GeneratorActivity>(
          tableName: 'generator_activities',
          fromJson: GeneratorActivity.fromJson,
        );

  final ActivityRepositoryBase<GeneratorActivity> _base;

  static const String _columns =
      'id, institution_id, reporting_period_id, created_by, updated_by, '
      'generator_type, fuel_type, monthly_fuel_consumption_litres, '
      'reporting_month, notes, created_at, updated_at';

  Future<List<GeneratorActivity>> fetchByPeriod({
    required String institutionId,
    required String reportingPeriodId,
  }) {
    return _base.fetchByPeriod(
      institutionId: institutionId,
      reportingPeriodId: reportingPeriodId,
      selectColumns: _columns,
    );
  }

  Future<GeneratorActivity> create({
    required String institutionId,
    required String reportingPeriodId,
    required String userId,
    required GeneratorActivityInput input,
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

  Future<GeneratorActivity> update({
    required String id,
    required String institutionId,
    required GeneratorActivityInput input,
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

