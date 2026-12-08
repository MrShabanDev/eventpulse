import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Registration review + confirm (FR-REG-05/06, UC-03).
/// The actual insert happens server-side in the `register_for_event` RPC
/// (atomic capacity + duplicate checks). Email/push failures never roll
/// back a successful registration (NFR-REL-04).
class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  bool _submitting = false;

  Future<void> _confirm() async {
    final online = await ConnectivityService(Connectivity()).isOnline;
    if (!online) {
      if (mounted) {
        context.showError(
          'No internet connection. The operation has not been completed.',
        );
      }
      return;
    }

    setState(() => _submitting = true);
    try {
      final ticket = await ref
          .read(registrationRepositoryProvider)
          .registerForEvent(widget.eventId);
      ref.invalidate(myTicketsProvider);
      ref.invalidate(myRegistrationsProvider);
      ref.invalidate(eventDetailProvider(widget.eventId));
      if (mounted) {
        context.go(AppRoutes.registrationSuccessPath(ticket.eventId));
      }
    } catch (e) {
      // Idempotent retry: already registered → show existing ticket.
      final user = ref.read(currentUserProvider);
      if (user != null) {
        final existing = await ref
            .read(registrationRepositoryProvider)
            .existingTicket(widget.eventId, user.id)
            .catchError((_) => null);
        if (existing != null && mounted) {
          context.go(AppRoutes.registrationSuccessPath(widget.eventId));
          return;
        }
      }
      if (mounted) context.showError(ErrorMessages.friendly(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventAsync = ref.watch(eventDetailProvider(widget.eventId));
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm registration')),
      body: eventAsync.when(
        data: (event) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Review your details', style: AppTextStyles.headline),
              const VSpace(AppDimensions.md),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.title, style: AppTextStyles.title),
                    const VSpace(AppDimensions.sm),
                    Text(
                      '${Formatters.date(event.date)} · '
                      '${Formatters.dateRange(event.startTime, event.endTime)}',
                      style: AppTextStyles.bodySmall,
                    ),
                    Text(event.venue, style: AppTextStyles.bodySmall),
                    const Divider(height: AppDimensions.xl),
                    Text('Attendee', style: AppTextStyles.label),
                    const VSpace(AppDimensions.sm),
                    Text(user?.fullName ?? '—', style: AppTextStyles.bodyMedium),
                    Text(user?.email ?? '', style: AppTextStyles.bodySmall),
                    Text(user?.phone ?? '', style: AppTextStyles.bodySmall),
                    const VSpace(AppDimensions.md),
                    Text(
                      'This is a free event. One QR ticket will be issued '
                      'to you after confirmation.',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const VSpace(AppDimensions.xl),
              AppButton(
                label: 'Confirm registration',
                icon: Icons.check_circle_rounded,
                isLoading: _submitting,
                onPressed: _confirm,
              ),
              const VSpace(AppDimensions.sm),
              AppButton(
                label: 'Cancel',
                variant: AppButtonVariant.ghost,
                onPressed: () => context.pop(),
              ),
            ],
          ),
        ),
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: ErrorMessages.friendly(e)),
      ),
    );
  }
}
