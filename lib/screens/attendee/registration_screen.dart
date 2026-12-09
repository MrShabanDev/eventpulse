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
    if (_submitting) return;
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) return;
    final repository = ref.read(registrationRepositoryProvider);
    final connectivity = ref.read(connectivityServiceProvider);
    setState(() => _submitting = true);
    try {
      final online = await connectivity.isOnline;
      if (!mounted || ref.read(currentUserProvider)?.id != userId) return;
      if (!online) {
        context.showError(
          'No internet connection. The operation has not been completed.',
        );
        return;
      }
      final ticket = await repository.registerForEvent(widget.eventId);
      if (!mounted || ref.read(currentUserProvider)?.id != userId) return;
      ref.invalidate(myTicketsProvider);
      ref.invalidate(myRegistrationsProvider);
      ref.invalidate(eventDetailProvider(widget.eventId));
      context.go(AppRoutes.registrationSuccessPath(ticket.eventId));
    } catch (e) {
      if (!mounted || ref.read(currentUserProvider)?.id != userId) return;
      // The RPC is idempotent. If its response was lost, reconcile with the
      // existing confirmed ticket without creating another registration.
      final existing = await repository
          .existingTicket(widget.eventId, userId)
          .catchError((_) => null);
      if (!mounted || ref.read(currentUserProvider)?.id != userId) return;
      if (existing != null) {
        ref.invalidate(myTicketsProvider);
        ref.invalidate(myRegistrationsProvider);
        ref.invalidate(eventDetailProvider(widget.eventId));
        context.go(AppRoutes.registrationSuccessPath(widget.eventId));
        return;
      }
      context.showError(ErrorMessages.friendly(e));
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
