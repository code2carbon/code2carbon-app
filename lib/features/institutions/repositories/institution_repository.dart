import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/supabase_service.dart';
import '../models/institution_model.dart';

/// Repository handling Supabase queries for institutions, memberships, and reporting periods.
class InstitutionRepository {
  SupabaseClient get _client {
    final client = SupabaseService.clientOrNull;
    if (client == null) {
      throw const AppException(
        'Supabase is not initialized. Check your connection configuration.',
      );
    }
    return client;
  }

  /// Fetches only active memberships for the current authenticated user along with institution details.
  Future<List<InstitutionMembership>> fetchActiveMemberships(
    String userId,
  ) async {
    final rows = await _client
        .from('institution_members')
        .select(
          'id, institution_id, user_id, role, status, joined_at, institutions(*)',
        )
        .eq('user_id', userId)
        .eq('status', 'active')
        .order('joined_at', ascending: true);

    return (rows as List<dynamic>)
        .map((e) => InstitutionMembership.fromJson(e as Map<String, dynamic>))
        .where((m) => m.isActive && m.institution != null)
        .toList();
  }

  /// Fetches reporting periods strictly scoped to [institutionId].
  Future<List<ReportingPeriod>> fetchReportingPeriods(
    String institutionId,
  ) async {
    final rows = await _client
        .from('reporting_periods')
        .select(
          'id, institution_id, name, start_date, end_date, status, created_by',
        )
        .eq('institution_id', institutionId)
        .order('start_date', ascending: false);

    return (rows as List<dynamic>)
        .map((e) => ReportingPeriod.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Atomically creates an institution, owner membership, and initial active reporting period
  /// via `create_institution_with_period` RPC in a single PostgreSQL transaction.
  Future<({Institution institution, ReportingPeriod period})>
      createInstitutionWithInitialPeriod({
    required CreateInstitutionInput input,
    required String userId,
  }) async {
    final rpcResult = await _client.rpc(
      'create_institution_with_period',
      params: {
        'p_name': input.name.trim(),
        'p_institution_type': input.institutionType,
        'p_address': input.address.trim(),
        'p_city': input.city.trim(),
        'p_state': input.state.trim(),
        'p_country':
            input.country.trim().isEmpty ? 'India' : input.country.trim(),
        'p_pincode': input.pincode.trim(),
        'p_contact_email': input.contactEmail.trim(),
        'p_contact_phone': input.contactPhone.trim(),
        'p_website': input.website?.trim().isEmpty ?? true
            ? null
            : input.website!.trim(),
        'p_campus_area': input.campusArea,
        'p_built_up_area': input.builtUpArea,
        'p_student_count': input.studentCount,
        'p_faculty_count': input.facultyCount,
        'p_total_population': input.totalPopulation,
        'p_period_name': input.periodName.trim(),
        'p_period_start_date': _formatDate(input.periodStartDate),
        'p_period_end_date': _formatDate(input.periodEndDate),
      },
    );

    final payload = rpcResult as Map<String, dynamic>;
    final institution = Institution.fromJson(
      payload['institution'] as Map<String, dynamic>,
    );
    final period = ReportingPeriod.fromJson(
      payload['period'] as Map<String, dynamic>,
    );
    return (institution: institution, period: period);
  }

  Future<ReportingPeriod> createReportingPeriod({
    required String institutionId,
    required String userId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final row = await _client
        .from('reporting_periods')
        .insert({
          'institution_id': institutionId,
          'name': name.trim(),
          'start_date': _formatDate(startDate),
          'end_date': _formatDate(endDate),
          'status': 'active',
          'created_by': userId,
        })
        .select(
          'id, institution_id, name, start_date, end_date, status, created_by',
        )
        .single();

    return ReportingPeriod.fromJson(row);
  }

  static String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

