import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../core/utils/validators.dart';
import '../../providers/data_providers.dart';
import '../../providers/auth_provider.dart';
import '../../models/enums.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/poster_image.dart';
import '../../widgets/common/section_header.dart';

/// Approve / reject with mandatory reason (FR-EVT-08/09/11, UC-02).
/// Decisions are recorded server-side with admin identity + timestamp.
class EventReviewDetailScreen extends ConsumerStatefulWidget {
  const EventReviewDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<EventReviewDetailScreen> createState() =>
      _EventReviewDetailScreenState();
}

class _EventReviewDetailScreenState
    extends ConsumerState<EventReviewDetailScreen> {
  bool _busy = false;

  Future<void> _approve() async {
    if (_busy) return;
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) return;
    setState(() => _busy = true);
    try {
      final confirmed = await AppDialogs.confirm(
        context: context,
        title: 'Approve this event?',
        message: 'The event will become publicly available for registration.',
        confirmLabel: 'Approve',
      );
      if (!confirmed || !mounted || ref.read(currentUserProvider)?.id != userId) return;
      await ref.read(adminRepositoryProvider).approveEvent(widget.eventId);
      if (!mounted || ref.read(currentUserProvider)?.id != userId) return;
      ref.invalidate(pendingReviewProvider);
      ref.invalidate(reviewEventsProvider);
      ref.invalidate(eventDetailProvider(widget.eventId));
      context.showSuccess('Event approved.');
      context.pop();
    } catch (e) {
      if (mounted && ref.read(currentUserProvider)?.id == userId) {
        context.showError(ErrorMessages.friendly(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject() async {
    if (_busy) return;
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) return;
    setState(() => _busy = true);
    try {
      final reason = await AppDialogs.input(
        context: context,
        title: 'Reject event',
        hint: 'Explain what needs to change…',
        multiline: true,
        validator: Validators.rejectionReason,
        confirmLabel: 'Reject',
      );
      if (reason == null || !mounted || ref.read(currentUserProvider)?.id != userId) return;
      await ref.read(adminRepositoryProvider).rejectEvent(widget.eventId, reason);
      if (!mounted || ref.read(currentUserProvider)?.id != userId) return;
      ref.invalidate(pendingReviewProvider);
      ref.invalidate(reviewEventsProvider);
      ref.invalidate(eventDetailProvider(widget.eventId));
      context.showSuccess('Event rejected. Organizer notified.');
      context.pop();
    } catch (e) {
      if (mounted && ref.read(currentUserProvider)?.id == userId) {
        context.showError(ErrorMessages.friendly(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventAsync = ref.watch(eventDetailProvider(widget.eventId));

    return Scaffold(
      appBar: AppBar(title: const Text('Review event')),
      body: eventAsync.when(
        data: (event) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                child: PosterImage(url: event.posterUrl, height: 180),
              ),
              const VSpace(AppDimensions.lg),
              Text(event.title, style: AppTextStyles.displayMedium),
              const VSpace(AppDimensions.sm),
              Text(event.description, style: AppTextStyles.bodyMedium),
              const VSpace(AppDimensions.lg),
              AppCard(
                child: Column(
                  children: [
                    _row('Category', event.categoryName ?? '—'),
                    const Divider(),
                    _row('Date', Formatters.date(event.date)),
                    _row(
                      'Time',
                      Formatters.dateRange(event.startTime, event.endTime),
                    ),
                    const Divider(),
                    _row('Venue', event.venue),
                    const Divider(),
                    _row('Capacity', '${event.capacity} seats'),
                    const Divider(),
                    _row('Organizer', event.organizerName ?? '—'),
                    if (event.contactEmail != null) ...[
                      const Divider(),
                      _row('Contact', event.contactEmail!),
                    ],
                  ],
                ),
              ),
              const VSpace(AppDimensions.xl),
              if (event.status == EventStatus.pendingReview) Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Reject',
                      icon: Icons.close_rounded,
                      variant: AppButtonVariant.danger,
                      isLoading: _busy,
                      onPressed: _reject,
                    ),
                  ),
                  const HSpace(AppDimensions.md),
                  Expanded(
                    child: AppButton(
                      label: 'Approve',
                      icon: Icons.check_rounded,
                      isLoading: _busy,
                      onPressed: _approve,
                    ),
                  ),
                ],
              ) else Text(
                'Current status: ${event.status.label}',
                style: AppTextStyles.label,
              ),
            ],
          ),
        ),
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: ErrorMessages.friendly(e)),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: AppTextStyles.caption),
          ),
          Expanded(child: Text(value, style: AppTextStyles.bodyMedium)),
        ],
      ),
    );
  }
}
