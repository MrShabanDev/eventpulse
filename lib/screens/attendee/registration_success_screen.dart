import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/result.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/qr_ticket_view.dart';
import '../../widgets/common/section_header.dart';

/// Registration confirmation + QR ticket (FR-REG-10, FR-TKT-01..04).
class RegistrationSuccessScreen extends ConsumerWidget {
  const RegistrationSuccessScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Your ticket')),
      body: user == null
          ? const ErrorState(message: 'Please sign in to view your ticket.')
          : FutureBuilder(
              future: ref
                  .read(registrationRepositoryProvider)
                  .existingTicket(eventId, user.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingState(message: 'Loading your ticket…');
                }
                if (snapshot.hasError) {
                  return ErrorState(
                    message: ErrorMessages.friendly(snapshot.error!),
                  );
                }
                final ticket = snapshot.data;
                if (ticket == null) {
                  return const ErrorState(
                    message: 'Ticket not found. Please check My Tickets.',
                  );
                }
                // A retry may return a ticket that was used or invalidated
                // while the request was in flight. Never present it as a new
                // valid admission, even when registration once succeeded.
                final (heading, description, icon, color) = switch (ticket.status) {
                  TicketStatus.valid => (
                    "You're registered!",
                    'Your ticket is ready. Show this QR code at the entrance.',
                    Icons.check_circle_rounded,
                    AppColors.success,
                  ),
                  TicketStatus.used => (
                    'Already checked in',
                    'This ticket has already been used for entry.',
                    Icons.check_circle_outline_rounded,
                    AppColors.deepTeal,
                  ),
                  TicketStatus.invalidated => (
                    'Ticket no longer valid',
                    'This ticket cannot be used for entry. Check the event details or My Tickets.',
                    Icons.cancel_outlined,
                    AppColors.deepTeal,
                  ),
                };
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(icon, size: 64, color: color),
                      const VSpace(AppDimensions.md),
                      Text(
                        heading,
                        style: AppTextStyles.displayMedium,
                        textAlign: TextAlign.center,
                      ),
                      const VSpace(AppDimensions.sm),
                      Text(
                        description,
                        style: AppTextStyles.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const VSpace(AppDimensions.xl),
                      QrTicketView(ticket: ticket),
                      const VSpace(AppDimensions.xl),
                      AppButton(
                        label: 'View my tickets',
                        icon: Icons.confirmation_number_rounded,
                        onPressed: () {
                          ref.read(bottomNavIndexProvider.notifier).state = 1;
                          context.go(AppRoutes.home);
                        },
                      ),
                      const VSpace(AppDimensions.sm),
                      AppButton(
                        label: 'Back to home',
                        variant: AppButtonVariant.outline,
                        onPressed: () {
                          ref.read(bottomNavIndexProvider.notifier).state = 0;
                          context.go(AppRoutes.home);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
