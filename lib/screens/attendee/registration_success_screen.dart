import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/result.dart';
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
      appBar: AppBar(title: const Text('Registration confirmed')),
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
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 64,
                        color: AppColors.success,
                      ),
                      const VSpace(AppDimensions.md),
                      Text(
                        "You're registered!",
                        style: AppTextStyles.displayMedium,
                        textAlign: TextAlign.center,
                      ),
                      const VSpace(AppDimensions.sm),
                      Text(
                        'Your ticket is ready. Show this QR code at the entrance.',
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
