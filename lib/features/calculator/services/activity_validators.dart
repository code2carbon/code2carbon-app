/// Reusable validation and date formatting helpers for activity records.
class ActivityValidators {
  ActivityValidators._();

  static String? validateNonNegativeInt(
    String? value, {
    String label = 'Value',
    int min = 0,
    int? max,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return '$label is required';
    final parsed = int.tryParse(trimmed);
    if (parsed == null) return '$label must be a whole number';
    if (parsed < min) return '$label must be at least $min';
    if (max != null && parsed > max) return '$label cannot exceed $max';
    return null;
  }

  static String? validateNonNegativeDouble(
    String? value, {
    String label = 'Value',
    double min = 0,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return '$label is required';
    final parsed = double.tryParse(trimmed);
    if (parsed == null) return '$label must be a valid number';
    if (parsed < min) return '$label cannot be less than $min';
    return null;
  }

  static DateTime firstDayOfMonth(DateTime date) =>
      DateTime(date.year, date.month, 1);

  static String formatSqlDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Generates all first-of-month DateTime choices within [startDate]..[endDate].
  static List<DateTime> monthsInRange(DateTime startDate, DateTime endDate) {
    final start = firstDayOfMonth(startDate);
    final end = firstDayOfMonth(endDate);
    final months = <DateTime>[];
    var cursor = start;
    while (!cursor.isAfter(end)) {
      months.add(cursor);
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }
    return months;
  }
}

