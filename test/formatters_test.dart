import 'package:eventpulse/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  test('date ranges use local calendar dates as well as local times', () {
    final start = DateTime.utc(2030, 1, 2, 1);
    final end = start.add(const Duration(hours: 2));
    final localStart = start.toLocal();
    final localEnd = end.toLocal();
    final sameDay = localStart.year == localEnd.year && localStart.month == localEnd.month && localStart.day == localEnd.day;
    final date = DateFormat('d MMM yyyy');
    final time = DateFormat('hh:mm a');
    final expected = sameDay
        ? '${date.format(localStart)} · ${time.format(localStart)} – ${time.format(localEnd)}'
        : '${date.format(localStart)} · ${time.format(localStart)} – ${date.format(localEnd)} · ${time.format(localEnd)}';
    expect(Formatters.dateRange(start, end), expected);
  });

  test('date ranges include both dates when the local range crosses midnight', () {
    expect(
      Formatters.dateRange(DateTime(2030, 1, 2, 23, 30), DateTime(2030, 1, 3, 1)),
      '2 Jan 2030 · 11:30 PM – 3 Jan 2030 · 01:00 AM',
    );
  });
}
