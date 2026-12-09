import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/utils/result.dart';
import '../../models/ticket.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/qr_ticket_view.dart';
import '../../widgets/ep/ep.dart';

class TicketDetailScreen extends ConsumerWidget {
  const TicketDetailScreen({super.key, required this.ticketId});
  final String ticketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickets = ref.watch(myTicketsProvider);
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Your ticket')),
      body: tickets.when(
        loading: () => const EPSpinner(message: 'Loading ticket…'),
        error: (error, _) => EPErrorState(
          message: ErrorMessages.friendly(error),
          onRetry: () => ref.invalidate(myTicketsProvider),
        ),
        data: (list) {
          Ticket? match;
          for (final ticket in list) {
            if (ticket.id == ticketId) {
              match = ticket;
              break;
            }
          }
          if (match == null) {
            return EPErrorState(
              message: 'Ticket not found.',
              onRetry: () => ref.invalidate(myTicketsProvider),
            );
          }
          final ticket = match;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(AppDimensions.lg),
                children: [
                  QrTicketView(ticket: ticket, attendeeName: user?.fullName),
                  const SizedBox(height: 16),
                  EPTicketActions(ticket: ticket),
                  const SizedBox(height: 12),
                  EPOutlineButton(
                    label: 'Rate this event',
                    icon: Icons.star_border_rounded,
                    onPressed: () =>
                        context.push(AppRoutes.feedbackPath(ticket.eventId)),
                  ),
                  const SizedBox(height: 12),
                  EPButton(
                    label: 'View event details',
                    variant: EPButtonVariant.ghost,
                    onPressed: () => context.push(
                      AppRoutes.eventDetailsPath(ticket.eventId),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
