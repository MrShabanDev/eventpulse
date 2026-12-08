import 'package:add_to_calendar/add_to_calendar.dart';

import '../../models/app_event.dart';

/// Add-to-device-calendar (FR-SHR-04, IF-SW-07).
class CalendarService {
  Future<bool> addEvent(AppEvent event) async {
    final addEvent = AddEvent(
      title: event.title,
      description: event.description,
      location: event.venue,
      startDate: event.startTime,
      endDate: event.endTime,
    );
    final result = await AddEventToCalendar.showAddEventToCalendar(addEvent);
    return result.isSuccess;
  }
}
