import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/services/calendar_service.dart';
import '../../core/services/share_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../models/app_event.dart';
import '../../models/enums.dart';
import '../../models/ticket.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/poster_image.dart';
import '../../widgets/ep/ep.dart';
import 'event_full_screen.dart';

/// Batch 1 event details with live event, registration and ticket data.
class EventDetailsScreen extends ConsumerWidget {
  const EventDetailsScreen({super.key, required this.eventId});
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(eventDetailProvider(eventId));
    final user = ref.watch(currentUserProvider);
    // Look up this event for this account, rather than the first page of all
    // tickets. The key prevents a previous account's cached state from being
    // displayed while a new account's registration is loading.
    final ticketKey = user == null ? null : (eventId: eventId, userId: user.id);
    final ticketState = ticketKey == null
        ? const AsyncData<Ticket?>(null)
        : ref.watch(registrationTicketProvider(ticketKey));

    return eventAsync.when(
      loading: () => const Scaffold(
        appBar: _LoadingAppBar(),
        body: EPSpinner(message: 'Loading event…'),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: EPErrorState(
          message: ErrorMessages.friendly(error),
          onRetry: () => ref.invalidate(eventDetailProvider(eventId)),
        ),
      ),
      data: (event) {
        final checkingTicket = ticketState.isLoading;
        final ticketFailed = !checkingTicket && ticketState.hasError;
        final ticketResolved = !checkingTicket && !ticketFailed && ticketState.hasValue;
        final currentTicket = ticketResolved ? ticketState.valueOrNull : null;
        final canRegister =
            event.isApproved && !event.isFull && event.isUpcoming;
        final canManage =
            user?.id == event.organizerId || user?.role == UserRole.admin;
        // Any confirmed registration takes priority, including used or
        // invalidated tickets whose actual status must remain accessible.
        if (event.isApproved && event.isUpcoming && event.isFull &&
            ticketResolved && currentTicket == null && !canManage) {
          return EventFullScreen(event: event);
        }
        final progress = event.capacity <= 0
            ? 0.0
            : (event.registrationCount / event.capacity)
                  .clamp(0.0, 1.0)
                  .toDouble();
        final seats = event.seatsLeft.clamp(
          0,
          event.capacity > 0 ? event.capacity : 0,
        );

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 260,
                pinned: true,
                backgroundColor: AppColors.deepTeal,
                foregroundColor: AppColors.white,
                actions: [
                  IconButton(
                    tooltip: 'Share event',
                    icon: const Icon(Icons.ios_share_rounded),
                    onPressed: () async {
                      try {
                        await ShareService().shareEventLink(
                          event,
                          AppConfig.eventLink(event.id),
                        );
                      } catch (error) {
                        if (context.mounted)
                          context.showError(ErrorMessages.friendly(error));
                      }
                    },
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'More event actions',
                    onSelected: (value) {
                      if (value == 'report')
                        context.push(AppRoutes.reportEventPath(event.id));
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'report',
                        child: Text('Report this event'),
                      ),
                    ],
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Hero(
                    tag: 'event-hero-${event.id}',
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PosterImage(url: event.posterUrl, height: 260),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.abyss.withOpacity(0.35),
                                AppColors.abyss.withOpacity(0.75),
                              ],
                            ),
                          ),
                        ),
                        Center(child: _HeroDate(event: event)),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (event.isApproved &&
                                  !event.isFull &&
                                  event.isUpcoming)
                                EPPill.approved('Open')
                              else if (event.isFull)
                                EPPill.full('Event full')
                              else
                                EPStatusBadge(status: event.status),
                              EPPill.neutral(
                                'Free entry',
                                icon: Icons.confirmation_number_outlined,
                              ),
                              if (event.categoryName != null)
                                EPPill.neutral(event.categoryName!),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(event.title, style: AppTextStyles.h1),
                          const SizedBox(height: 12),
                          EPPill.neutral(
                            Formatters.countdown(event.startTime),
                            icon: Icons.schedule_rounded,
                          ),
                          const SizedBox(height: 20),
                          EPDarkCard(
                            padding: const EdgeInsets.all(18),
                            child: Row(
                              children: [
                                SizedBox(
                                  height: 60,
                                  width: 60,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox.expand(
                                        child: CircularProgressIndicator(
                                          value: progress,
                                          strokeWidth: 6,
                                          backgroundColor: AppColors.glassDark,
                                          color: AppColors.mint,
                                        ),
                                      ),
                                      Text(
                                        '${(progress * 100).round()}%',
                                        style: AppTextStyles.label.copyWith(
                                          color: AppColors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$seats spots left',
                                        style: AppTextStyles.h2.copyWith(
                                          color: AppColors.white,
                                        ),
                                      ),
                                      Text(
                                        '${event.registrationCount} of ${event.capacity} registered',
                                        style: AppTextStyles.onBrandSmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = constraints.maxWidth < 310
                                  ? 1
                                  : 3;
                              final width =
                                  (constraints.maxWidth - (columns - 1) * 8) /
                                  columns;
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _DetailTile(
                                    width: width,
                                    icon: Icons.calendar_today_outlined,
                                    title: Formatters.dateShort(event.date),
                                    subtitle: Formatters.time(event.startTime),
                                  ),
                                  _DetailTile(
                                    width: width,
                                    icon: Icons.place_outlined,
                                    title: 'Venue',
                                    subtitle: event.venue,
                                  ),
                                  _DetailTile(
                                    width: width,
                                    icon: Icons.confirmation_number_outlined,
                                    title: 'Free',
                                    subtitle: 'Entry pass',
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          EPCard(
                            color: AppColors.mist,
                            elevated: false,
                            child: Row(
                              children: [
                                EPAvatar(
                                  name: event.organizerName ?? 'Organizer',
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        event.organizerName ?? 'Organizer',
                                        style: AppTextStyles.title,
                                      ),
                                      Text(
                                        'Event organizer',
                                        style: AppTextStyles.caption,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text('About this event', style: AppTextStyles.h2),
                          const SizedBox(height: 8),
                          Text(event.description, style: AppTextStyles.body),
                          const SizedBox(height: 16),
                          Text('Time', style: AppTextStyles.label),
                          Text(
                            '${Formatters.time(event.startTime)} – ${Formatters.time(event.endTime)}',
                            style: AppTextStyles.bodyMedium,
                          ),
                          if (event.contactEmail != null &&
                              event.contactEmail!.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text('Contact email', style: AppTextStyles.label),
                            Text(
                              event.contactEmail!,
                              style: AppTextStyles.bodyMedium,
                            ),
                          ],
                          if (event.contactPhone != null &&
                              event.contactPhone!.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text('Contact phone', style: AppTextStyles.label),
                            Text(
                              event.contactPhone!,
                              style: AppTextStyles.bodyMedium,
                            ),
                          ],
                          if (event.status == EventStatus.rejected &&
                              event.rejectionReason != null) ...[
                            const SizedBox(height: 16),
                            EPCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Rejection reason',
                                    style: AppTextStyles.title,
                                  ),
                                  Text(
                                    event.rejectionReason!,
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          EPOutlineButton(
                            label: 'Add to calendar',
                            icon: Icons.calendar_month_outlined,
                            onPressed: () async {
                              try {
                                final ok = await CalendarService().addEvent(
                                  event,
                                );
                                if (context.mounted) {
                                  if (ok) {
                                    context.showInfo(
                                      'Calendar action completed.',
                                    );
                                  } else {
                                    context.showError(
                                      'Could not open the calendar.',
                                    );
                                  }
                                }
                              } catch (error) {
                                if (context.mounted)
                                  context.showError(
                                    ErrorMessages.friendly(error),
                                  );
                              }
                            },
                          ),
                          if (canManage) ...[
                            const SizedBox(height: 12),
                            EPOutlineButton(
                              label: 'Manage event',
                              icon: Icons.settings_outlined,
                              onPressed: () => context.push(
                                AppRoutes.eventManagePath(event.id),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: EPCtaBar(
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Entry', style: AppTextStyles.caption),
                        Text('Free', style: AppTextStyles.h2),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: EPPrimaryButton(
                        label: checkingTicket
                            ? 'Checking registration…'
                            : ticketFailed
                            ? 'Retry registration check'
                            : currentTicket != null
                            ? 'My registration'
                            : canRegister
                            ? 'Register'
                            : event.isFull
                            ? 'Event full'
                            : 'Registration closed',
                        trailingIcon: ticketFailed
                            ? Icons.refresh_rounded
                            : !checkingTicket && (currentTicket != null || canRegister)
                            ? Icons.arrow_forward_rounded
                            : null,
                        onPressed: checkingTicket
                            ? null
                            : ticketFailed && ticketKey != null
                            ? () => ref.invalidate(registrationTicketProvider(ticketKey))
                            : currentTicket != null || canRegister
                            ? () => context.push(
                                AppRoutes.registerEventPath(event.id),
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LoadingAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _LoadingAppBar();
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
  @override
  Widget build(BuildContext context) => AppBar();
}

class _HeroDate extends StatelessWidget {
  const _HeroDate({required this.event});
  final AppEvent event;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.glassDark,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.glassBorderDark),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${event.date.day}',
              style: AppTextStyles.display.copyWith(
                color: AppColors.white,
                fontSize: 50,
                height: 1,
              ),
            ),
            Text(
              '${Formatters.monthShort(event.date).toUpperCase()} · ${Formatters.weekdayShort(event.date).toUpperCase()}',
              style: AppTextStyles.label.copyWith(
                color: AppColors.white,
                letterSpacing: 1.5,
              ),
            ),
            Text(
              Formatters.time(event.startTime),
              style: AppTextStyles.onBrandSmall,
            ),
          ],
        ),
      ),
    ),
  );
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.width,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final double width;
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: EPCard(
      elevated: false,
      color: AppColors.accentSoft,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.teal),
          const SizedBox(height: 12),
          Text(title, style: AppTextStyles.label),
          Text(subtitle, style: AppTextStyles.caption),
        ],
      ),
    ),
  );
}
