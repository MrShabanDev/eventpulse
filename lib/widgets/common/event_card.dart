import 'package:flutter/material.dart';

import '../../models/app_event.dart';
import '../ep/ep_chip.dart';
import '../ep/ep_event_card.dart';

/// Compatibility adapter; the event row is implemented once in EPEventCard.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.showStatus = false,
  });
  final AppEvent event;
  final VoidCallback onTap;
  final bool showStatus;

  @override
  Widget build(BuildContext context) => EPEventCard(
    event: event,
    onTap: onTap,
    status: showStatus ? EPStatusBadge(status: event.status) : null,
  );
}
