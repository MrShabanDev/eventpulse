import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/qr_ticket_view.dart';
import '../../widgets/common/section_header.dart';

/// Full-screen QR ticket (FR-TKT-03) + feedback entry (FR-FBK-01).
class TicketDetailScreen extends ConsumerWidget {
  const TicketDetailScreen({super.key, required this.ticketId});

  final String ticketId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(myTicketsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Your ticket')),
      body: ticketsAsync.when(
        data: (tickets) {
          Ticket? ticket;
          for (final t in tickets) {
            if (t.id == ticketId) ticket = t;
          }
          if (ticket == null) {
            return const ErrorState(message: 'Ticket not found.');
          }
          final t = ticket;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                QrTicketView(ticket: t),
                const VSpace(AppDimensions.xl),
                AppButton(
                  label: 'Rate this event',
                  icon: Icons.star_border_rounded,
                  variant: AppButtonVariant.outline,
                  onPressed: () =>
                      context.push(AppRoutes.feedbackPath(t.eventId)),
                ),
                const VSpace(AppDimensions.sm),
                AppButton(
                  label: 'View event details',
                  variant: AppButtonVariant.ghost,
                  onPressed: () =>
                      context.push(AppRoutes.eventDetailsPath(t.eventId)),
                ),
              ],
            ),
          );
        },
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: ErrorMessages.friendly(e)),
      ),
    );
  }
}
