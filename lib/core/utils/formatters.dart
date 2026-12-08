import 'package:intl/intl.dart';

/// Date/time/number formatting helpers used across all screens.
class Formatters {
  Formatters._();

  static final DateFormat _date = DateFormat('EEE, d MMM yyyy');
  static final DateFormat _dateShort = DateFormat('d MMM yyyy');
  static final DateFormat _time = DateFormat('hh:mm a');
  static final DateFormat _dateTime = DateFormat('d MMM yyyy, hh:mm a');
  static final DateFormat _relative = DateFormat('d MMM, hh:mm a');

  static String date(DateTime? value) =>
      value == null ? '—' : _date.format(value);

  static String dateShort(DateTime? value) =>
      value == null ? '—' : _dateShort.format(value);

  static String time(DateTime? value) =>
      value == null ? '—' : _time.format(value);

  static String dateTime(DateTime? value) =>
      value == null ? '—' : _dateTime.format(value);

  static String relative(DateTime? value) =>
      value == null ? '—' : _relative.format(value);

  static String dateRange(DateTime? start, DateTime? end) {
    if (start == null) return '—';
    if (end == null) return date(start);
    return '${dateShort(start)} · ${time(start)} – ${time(end)}';
  }

  /// Attendance percentage per FR-RPT-04:
  /// (Checked-in / Confirmed registrations) × 100, one decimal place.
  /// Returns null (displayed as "N/A") when there are no registrations.
  static double? attendancePercentage({
    required int checkedIn,
    required int registrations,
  }) {
    if (registrations <= 0) return null;
    final value = (checkedIn / registrations) * 100;
    return double.parse(value.toStringAsFixed(1));
  }

  static String attendanceLabel({
    required int checkedIn,
    required int registrations,
  }) {
    final pct = attendancePercentage(
      checkedIn: checkedIn,
      registrations: registrations,
    );
    return pct == null ? 'N/A' : '${pct.toStringAsFixed(1)}%';
  }

  /// "x seats left" / "Full" helper for event cards and details.
  static String seatsLeftLabel({required int capacity, required int taken}) {
    final left = capacity - taken;
    if (left <= 0) return 'Full';
    if (left == 1) return '1 seat left';
    return '$left seats left';
  }
}
