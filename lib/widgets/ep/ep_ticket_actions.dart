import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/services/calendar_service.dart';
import '../../core/services/share_service.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../models/ticket.dart';
import '../../providers/data_providers.dart';
import 'ep_button.dart';

/// Share event details or open a calendar using the ticket's actual event.
class EPTicketActions extends ConsumerStatefulWidget {
  const EPTicketActions({super.key, required this.ticket});
  final Ticket ticket;

  @override
  ConsumerState<EPTicketActions> createState() => _EPTicketActionsState();
}

class _EPTicketActionsState extends ConsumerState<EPTicketActions> {
  String? _busy;

  Future<void> _run(String action) async {
    if (_busy != null) return;
    setState(() => _busy = action);
    try {
      final event = await ref
          .read(eventRepositoryProvider)
          .getById(widget.ticket.eventId);
      if (action == 'share') {
        await ShareService().shareEventLink(
          event,
          AppConfig.eventLink(event.id),
        );
      } else {
        final ok = await CalendarService().addEvent(event);
        if (mounted) {
          if (ok) {
            context.showInfo('Calendar action completed.');
          } else {
            context.showError('Could not open the calendar.');
          }
        }
      }
    } catch (error) {
      if (mounted) context.showError(ErrorMessages.friendly(error));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final share = EPOutlineButton(
      label: 'Share event',
      icon: Icons.ios_share_rounded,
      isLoading: _busy == 'share',
      onPressed: _busy == null ? () => _run('share') : null,
    );
    final calendar = EPPrimaryButton(
      label: 'Add to calendar',
      icon: Icons.calendar_today_outlined,
      isLoading: _busy == 'calendar',
      onPressed: _busy == null ? () => _run('calendar') : null,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.3) {
          return Column(
            children: [share, const SizedBox(height: 10), calendar],
          );
        }
        return Row(
          children: [
            Expanded(child: share),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: calendar),
          ],
        );
      },
    );
  }
}
