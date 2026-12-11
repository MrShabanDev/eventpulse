import 'package:eventpulse/core/utils/event_search_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('discovery filter quotes a normal query', () {
    expect(
      eventSearchFilter('  tech  '),
      'title.ilike."%tech%",description.ilike."%tech%",venue.ilike."%tech%"',
    );
  });

  test('reserved characters remain inside the quoted search value', () {
    const quoted = r'"%event, (room) \"A\" \\\\ north%"';
    expect(
      eventSearchFilter('event, (room) "A" \\ north'),
      'title.ilike.$quoted,description.ilike.$quoted,venue.ilike.$quoted',
    );
  });
}
