import 'package:add_2_calendar/add_2_calendar.dart';

import '../../models/app_event.dart';

/// Opens the device's calendar confirmation UI with the actual event details.
class CalendarService {
  Future<bool> addEvent(AppEvent event) {
    return Add2Calendar.addEvent2Cal(
      Event(
        title: event.title,
        description: event.description,
        location: event.venue,
        startDate: event.startTime,
        endDate: event.endTime,
      ),
    );
  }
}
