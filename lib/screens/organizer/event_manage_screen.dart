import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/services/share_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../models/enums.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/poster_image.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/status_badge.dart';

/// Organizer event management hub (FR-EVT-05/06/13, FR-SHR-01/02,
/// FR-RPT-*, FR-VOL-*, FR-SEA-*).
class EventManageScreen extends ConsumerWidget {
  const EventManageScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(eventDetailProvider(eventId));

    return Scaffold(
      appBar: AppBar(title: const Text('Manage event')),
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
              Row(
                children: [
                  Expanded(
                    child: Text(event.title, style: AppTextStyles.headline),
                  ),
                  StatusBadge(status: event.status),
                ],
              ),
              const VSpace(AppDimensions.sm),
              Text(
                Formatters.dateRange(event.startTime, event.endTime),
                style: AppTextStyles.bodySmall,
              ),
              Text(event.venue, style: AppTextStyles.bodySmall),
              if (event.rejectionReason != null &&
                  event.status == EventStatus.rejected) ...[
                const VSpace(AppDimensions.md),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rejection reason',
                        style: AppTextStyles.label.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                      const VSpace(AppDimensions.sm),
                      Text(
                        event.rejectionReason!,
                        style: AppTextStyles.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
              const VSpace(AppDimensions.xl),
              const SectionHeader(title: 'Actions'),
              const VSpace(AppDimensions.md),
              _action(
                context,
                icon: Icons.edit_rounded,
                label: 'Edit event',
                enabled:
                    event.status == EventStatus.draft ||
                    event.status == EventStatus.rejected,
                hint: 'Only drafts and rejected events can be edited.',
                onTap: () => context.push(AppRoutes.editEventPath(event.id)),
              ),
              _action(
                context,
                icon: Icons.people_rounded,
                label: 'Registrations & attendees',
                onTap: () =>
                    context.push(AppRoutes.eventRegistrationsPath(event.id)),
              ),
              _action(
                context,
                icon: Icons.bar_chart_rounded,
                label: 'Attendance report',
                onTap: () =>
                    context.push(AppRoutes.attendanceReportPath(event.id)),
              ),
              _action(
                context,
                icon: Icons.volunteer_activism_rounded,
                label: 'Volunteers',
                onTap: () => context.push(AppRoutes.volunteersPath(event.id)),
              ),
              _action(
                context,
                icon: Icons.event_seat_rounded,
                label: 'Request additional seats',
                enabled: event.isApproved && event.isFull,
                hint: 'Available when an approved event is full.',
                onTap: () => context.push(AppRoutes.seatRequestPath(event.id)),
              ),
              _action(
                context,
                icon: Icons.star_rounded,
                label: 'View feedback',
                onTap: () =>
                    context.push(AppRoutes.organizerFeedbackPath(event.id)),
              ),
              _action(
                context,
                icon: Icons.share_rounded,
                label: 'Share event link',
                enabled: event.isApproved,
                hint: 'Only approved events can be shared.',
                onTap: () async {
                  try {
                    await ShareService().shareEventLink(event, AppConfig.eventLink(event.id));
                  } catch (e) {
                    if (context.mounted) context.showError(ErrorMessages.friendly(e));
                  }
                },
              ),
              _action(
                context,
                icon: Icons.image_outlined,
                label: 'Share poster',
                enabled: event.isApproved && event.posterUrl != null,
                hint: 'An approved event with an uploaded poster is required.',
                onTap: () async {
                  try {
                    await ShareService().sharePoster(event);
                  } catch (e) {
                    if (context.mounted) context.showError(ErrorMessages.friendly(e));
                  }
                },
              ),
              _action(
                context,
                icon: Icons.qr_code_scanner_rounded,
                label: 'Scan tickets',
                enabled: event.isApproved,
                hint: 'Scanning is available for approved events.',
                onTap: () => context.push(AppRoutes.scannerPath(event.id)),
              ),
              const VSpace(AppDimensions.lg),
              if (event.status != EventStatus.cancelled)
                AppButton(
                  label: 'Cancel event',
                  icon: Icons.cancel_rounded,
                  variant: AppButtonVariant.danger,
                  onPressed: () async {
                    final confirmed = await AppDialogs.confirm(
                      context: context,
                      title: 'Cancel this event?',
                      message:
                          'All issued tickets will be invalidated and '
                          'registered attendees will be notified.',
                      confirmLabel: 'Cancel event',
                      destructive: true,
                    );
                    if (!confirmed || !context.mounted) return;
                    try {
                      await ref.read(eventRepositoryProvider).cancel(event.id);
                      ref.invalidate(eventDetailProvider(eventId));
                      ref.invalidate(myEventsProvider);
                      if (context.mounted) {
                        context.showSuccess('Event cancelled.');
                      }
                    } catch (e) {
                      if (context.mounted) {
                        context.showError(ErrorMessages.friendly(e));
                      }
                    }
                  },
                ),
            ],
          ),
        ),
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: ErrorMessages.friendly(e)),
      ),
    );
  }

  Widget _action(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool enabled = true,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.sm),
      child: AppCard(
        onTap: enabled ? onTap : null,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: enabled ? AppColors.primarySoft : AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
              child: Icon(
                icon,
                color: enabled ? AppColors.primary : AppColors.textHint,
              ),
            ),
            const HSpace(AppDimensions.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: enabled
                          ? AppColors.textPrimary
                          : AppColors.textHint,
                    ),
                  ),
                  if (!enabled && hint != null)
                    Text(hint, style: AppTextStyles.caption),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
