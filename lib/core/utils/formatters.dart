import 'package:intl/intl.dart';

/// Date/time/number formatting helpers used across all screens.
class Formatters {
  Formatters._();

  static final DateFormat _date = DateFormat('EEE, d MMM yyyy');
  static final DateFormat _dateShort = DateFormat('d MMM yyyy');
  static final DateFormat _time = DateFormat('hh:mm a');
  static final DateFormat _dateTime = DateFormat('d MMM yyyy, hh:mm a');
  static final DateFormat _relative = DateFormat('d MMM, hh:mm a');
  static final DateFormat _dayMonth = DateFormat('d MMM');
  static final DateFormat _monthShort = DateFormat('MMM');
  static final DateFormat _weekdayShort = DateFormat('EEE');

  static String date(DateTime? value) =>
      value == null ? '—' : _date.format(value);

  static String dateShort(DateTime? value) =>
      value == null ? '—' : _dateShort.format(value);

  static String time(DateTime? value) =>
      value == null ? '—' : _time.format(value.toLocal());

  static String dateTime(DateTime? value) =>
      value == null ? '—' : _dateTime.format(value.toLocal());

  static String relative(DateTime? value) =>
      value == null ? '—' : _relative.format(value.toLocal());

  /// Notification timestamps use local calendar days rather than assuming that
  /// every day is exactly 24 hours (which is false across DST transitions).
  static String notificationTime(DateTime? value, {DateTime? now}) {
    if (value == null) return '—';
    final local = value.toLocal();
    final current = (now ?? DateTime.now()).toLocal();
    final elapsed = current.difference(local);
    if (elapsed.isNegative) return dateTime(local);
    final today = DateTime(current.year, current.month, current.day);
    final day = DateTime(local.year, local.month, local.day);
    if (day == today) {
      if (elapsed.inMinutes < 1) return 'Just now';
      if (elapsed.inHours < 1) {
        final minutes = elapsed.inMinutes;
        return '$minutes min ago';
      }
      final hours = elapsed.inHours;
      return '$hours ${hours == 1 ? 'hour' : 'hours'} ago';
    }
    if (day == DateTime(current.year, current.month, current.day - 1)) {
      return 'Yesterday';
    }
    return current.year == local.year ? _dayMonth.format(local) : _dateShort.format(local);
  }

  static String monthShort(DateTime value) => _monthShort.format(value);

  static String weekdayShort(DateTime value) => _weekdayShort.format(value);

  static String dateRange(DateTime? start, DateTime? end) {
    if (start == null) return '—';
    final localStart = start.toLocal();
    if (end == null) return date(localStart);
    final localEnd = end.toLocal();
    final sameDay = localStart.year == localEnd.year &&
        localStart.month == localEnd.month && localStart.day == localEnd.day;
    if (!sameDay) {
      return '${dateShort(localStart)} · ${time(localStart)} – ${dateShort(localEnd)} · ${time(localEnd)}';
    }
    return '${dateShort(localStart)} · ${time(localStart)} – ${time(localEnd)}';
  }

  /// "Starts in 2d 04h" / "Started 3h ago" countdown label (Batch 1).
  static String countdown(DateTime target) {
    final diff = target.difference(DateTime.now());
    if (diff.isNegative) {
      final ago = -diff;
      if (ago.inDays > 0) return 'Started ${ago.inDays}d ago';
      if (ago.inHours > 0) return 'Started ${ago.inHours}h ago';
      return 'Started ${ago.inMinutes}m ago';
    }
    if (diff.inDays > 0) {
      final hours = diff.inHours % 24;
      return 'Starts in ${diff.inDays}d ${hours.toString().padLeft(2, '0')}h';
    }
    if (diff.inHours > 0) return 'Starts in ${diff.inHours}h';
    if (diff.inMinutes > 0) return 'Starts in ${diff.inMinutes}m';
    return 'Starting now';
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
