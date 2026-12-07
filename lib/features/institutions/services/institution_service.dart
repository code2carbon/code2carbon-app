import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../models/institution_model.dart';
import '../repositories/institution_repository.dart';

/// Business logic, form validation, and error mapping for institutions & workspaces.
class InstitutionService {
  final InstitutionRepository _repository;

  InstitutionService({InstitutionRepository? repository})
      : _repository = repository ?? InstitutionRepository();

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static const List<({String value, String label})> institutionTypes = [
    (value: 'university', label: 'University / College'),
    (value: 'school', label: 'School'),
    (value: 'research_institute', label: 'Research Institute'),
    (value: 'technical_campus', label: 'Technical / Engineering Campus'),
    (value: 'educational', label: 'Other Educational Institution'),
  ];

  static String displayTypeLabel(String typeValue) {
    for (final item in institutionTypes) {
      if (item.value == typeValue) return item.label;
    }
    return 'Educational Institution';
  }

  /// Computes standard fiscal year defaults (April 1 - March 31).
  static ({String name, DateTime startDate, DateTime endDate})
      defaultReportingPeriod([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    final fyStartYear = now.month >= 4 ? now.year : now.year - 1;
    final fyEndShort = ((fyStartYear + 1) % 100).toString().padLeft(2, '0');
    return (
      name: 'FY $fyStartYear-$fyEndShort',
      startDate: DateTime(fyStartYear, 4, 1),
      endDate: DateTime(fyStartYear + 1, 3, 31),
    );
  }

  static String? validateRequiredName(String? value, {String label = 'Name'}) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return '$label is required';
    if (trimmed.length < 2) return '$label must be at least 2 characters';
    return null;
  }

  static String? validateOptionalEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (!_emailRegex.hasMatch(trimmed)) return 'Enter a valid email address';
    return null;
  }

  static String? validateOptionalNonNegativeDouble(
    String? value, {
    String label = 'Value',
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null) return '$label must be a valid number';
    if (parsed < 0) return '$label cannot be negative';
    return null;
  }

  static String? validateOptionalNonNegativeInt(
    String? value, {
    String label = 'Count',
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null) return '$label must be a whole number';
    if (parsed < 0) return '$label cannot be negative';
    return null;
  }

  static String? validatePeriodDates(DateTime startDate, DateTime endDate) {
    if (!endDate.isAfter(startDate)) {
      return 'Period end date must be after start date';
    }
    return null;
  }

  Future<List<InstitutionMembership>> loadActiveMemberships(String userId) {
    return _repository.fetchActiveMemberships(userId);
  }

  Future<List<ReportingPeriod>> loadReportingPeriods(String institutionId) {
    return _repository.fetchReportingPeriods(institutionId);
  }

  Future<({Institution institution, ReportingPeriod period})> createInstitution({
    required CreateInstitutionInput input,
    required String userId,
  }) async {
    final nameErr = validateRequiredName(input.name, label: 'Institution name');
    if (nameErr != null) throw AppException(nameErr);

    final periodNameErr =
        validateRequiredName(input.periodName, label: 'Reporting period name');
    if (periodNameErr != null) throw AppException(periodNameErr);

    final dateErr =
        validatePeriodDates(input.periodStartDate, input.periodEndDate);
    if (dateErr != null) throw AppException(dateErr);

    return _repository.createInstitutionWithInitialPeriod(
      input: input,
      userId: userId,
    );
  }

  Future<ReportingPeriod> createReportingPeriod({
    required String institutionId,
    required String userId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final nameErr = validateRequiredName(name, label: 'Reporting period name');
    if (nameErr != null) throw AppException(nameErr);

    final dateErr = validatePeriodDates(startDate, endDate);
    if (dateErr != null) throw AppException(dateErr);

    return _repository.createReportingPeriod(
      institutionId: institutionId,
      userId: userId,
      name: name,
      startDate: startDate,
      endDate: endDate,
    );
  }

  static String mapErrorMessage(Object error) {
    if (error is AppException) return error.message;
    if (error is PostgrestException) {
      debugPrint(
        'PostgrestException(code: ${error.code}, message: ${error.message}, details: ${error.details}, hint: ${error.hint})',
      );
      final msg = error.message.toLowerCase();
      if (msg.contains('row-level security') || error.code == '42501') {
        return 'Permission error (${error.message}).';
      }
      if (msg.contains('overlap')) {
        return 'Reporting period dates overlap an existing period.';
      }
      return error.message;
    }
    if (error is SocketException || error is TimeoutException) {
      return 'Network error. Please check your internet connection.';
    }
    return 'Unable to complete institution operation. Please try again.';
  }
}

