import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/services/calendar_service.dart';
import '../../core/services/share_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/poster_image.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/common/status_badge.dart';

/// Event details (FR-REG-04): title, description, category, date/time,
/// venue, poster, organizer, contact, availability + actions
/// (register, calendar, share, report).
class EventDetailsScreen extends ConsumerWidget {
  const EventDetailsScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(eventDetailProvider(eventId));
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      body: eventAsync.when(
        data: (event) {
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 260,
                pinned: true,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.share_rounded),
                    onPressed: () {
                      final link =
                          '${AppConfig.publicEventLinkBase}/${event.id}';
                      ShareService().shareEventLink(event, link);
                    },
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'report') {
                        context.push(AppRoutes.reportEventPath(event.id));
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'report',
                        child: Text('Report this event'),
                      ),
                    ],
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: PosterImage(url: event.posterUrl, height: 260),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (event.categoryName != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.md,
                                vertical: AppDimensions.xs,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusFull,
                                ),
                              ),
                              child: Text(
                                event.categoryName!,
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          const Spacer(),
                          StatusBadge(status: event.status),
                        ],
                      ),
                      const VSpace(AppDimensions.md),
                      Text(event.title, style: AppTextStyles.displayMedium),
                      const VSpace(AppDimensions.sm),
                      Text(event.description, style: AppTextStyles.bodyMedium),
                      const VSpace(AppDimensions.lg),
                      AppCard(
                        child: Column(
                          children: [
                            _row(
                              Icons.calendar_today_rounded,
                              'Date',
                              Formatters.date(event.date),
                            ),
                            const Divider(),
                            _row(
                              Icons.schedule_rounded,
                              'Time',
                              Formatters.dateRange(
                                event.startTime,
                                event.endTime,
                              ),
                            ),
                            const Divider(),
                            _row(
                              Icons.location_on_outlined,
                              'Venue',
                              event.venue,
                            ),
                            const Divider(),
                            _row(
                              Icons.person_outline_rounded,
                              'Organizer',
                              event.organizerName ?? '—',
                            ),
                            if (event.contactEmail != null) ...[
                              const Divider(),
                              _row(
                                Icons.email_outlined,
                                'Contact',
                                event.contactEmail!,
                              ),
                            ],
                            if (event.contactPhone != null) ...[
                              const Divider(),
                              _row(
                                Icons.phone_outlined,
                                'Phone',
                                event.contactPhone!,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const VSpace(AppDimensions.lg),
                      AppCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Availability',
                                    style: AppTextStyles.label,
                                  ),
                                  const VSpace(4),
                                  Text(
                                    Formatters.seatsLeftLabel(
                                      capacity: event.capacity,
                                      taken: event.registrationCount,
                                    ),
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 120,
                              child: LinearProgressIndicator(
                                value: event.capacity == 0
                                    ? 0
                                    : event.registrationCount /
                                        event.capacity,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusFull,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (event.rejectionReason != null &&
                          event.status == EventStatus.rejected) ...[
                        const VSpace(AppDimensions.lg),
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
                      const VSpace(AppDimensions.xxl),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const LoadingState(message: 'Loading event…'),
        error: (e, _) => ErrorState(
          message: ErrorMessages.friendly(e),
          onRetry: () => ref.invalidate(eventDetailProvider(eventId)),
        ),
      ),
      bottomNavigationBar: eventAsync.maybeWhen(
        data: (event) {
          final isOrganizer = user?.id == event.organizerId;
          final isAdmin = user?.role == UserRole.admin;
          final canRegister =
              event.isApproved && !event.isFull && event.isUpcoming;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isOrganizer || isAdmin)
                    AppButton(
                      label: 'Manage event',
                      icon: Icons.settings_rounded,
                      variant: AppButtonVariant.outline,
                      onPressed: () => context.push(
                        AppRoutes.eventManagePath(event.id),
                      ),
                    ),
                  if (isOrganizer || isAdmin)
                    const VSpace(AppDimensions.sm),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Add to calendar',
                          icon: Icons.calendar_month_rounded,
                          variant: AppButtonVariant.secondary,
                          onPressed: () async {
                            final ok =
                                await CalendarService().addEvent(event);
                            if (context.mounted) {
                              ok
                                  ? context.showSuccess(
                                      'Added to your calendar.')
                                  : context.showError(
                                      'Could not open calendar.');
                            }
                          },
                        ),
                      ),
                      const HSpace(AppDimensions.md),
                      Expanded(
                        flex: 2,
                        child: AppButton(
                          label: canRegister
                              ? 'Register (Free)'
                              : event.isFull
                                  ? 'Event Full'
                                  : 'Registration Closed',
                          icon: Icons.how_to_reg_rounded,
                          onPressed: canRegister
                              ? () => context.push(
                                    AppRoutes.registerEventPath(event.id),
                                  )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
        orElse: () => null,
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const HSpace(AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                const SizedBox(height: 2),
                Text(value, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
