import 'package:eventpulse/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FR-RPT-04 attendance percentage', () {
    test('calculates (checked-in / registrations) × 100 to one decimal', () {
      expect(
        Formatters.attendancePercentage(checkedIn: 75, registrations: 100),
        75.0,
      );
      expect(
        Formatters.attendancePercentage(checkedIn: 1, registrations: 3),
        33.3,
      );
    });

    test('returns null (N/A) when there are no registrations', () {
      expect(
        Formatters.attendancePercentage(checkedIn: 0, registrations: 0),
        isNull,
      );
      expect(
        Formatters.attendanceLabel(checkedIn: 0, registrations: 0),
        'N/A',
      );
    });

    test('formats the label with a percent sign', () {
      expect(
        Formatters.attendanceLabel(checkedIn: 9, registrations: 10),
        '90.0%',
      );
    });
  });

  group('seats left label', () {
    test('full, single and multiple cases', () {
      expect(
        Formatters.seatsLeftLabel(capacity: 10, taken: 10),
        'Full',
      );
      expect(
        Formatters.seatsLeftLabel(capacity: 10, taken: 9),
        '1 seat left',
      );
      expect(
        Formatters.seatsLeftLabel(capacity: 10, taken: 3),
        '7 seats left',
      );
    });
  });
}
