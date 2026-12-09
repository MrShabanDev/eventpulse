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
import '../../models/app_event.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/poster_image.dart';
import '../../widgets/ep/ep.dart';

/// Organizer event management hub. Permissions remain enforced by the
/// backend; unavailable actions explain why they cannot be used.
class EventManageScreen extends ConsumerStatefulWidget {
  const EventManageScreen({super.key, required this.eventId});
  final String eventId;

  @override
  ConsumerState<EventManageScreen> createState() => _EventManageScreenState();
}

class _EventManageScreenState extends ConsumerState<EventManageScreen> {
  bool _cancelling = false;

  Future<void> _cancelEvent(AppEvent event) async {
    final userId = ref.read(currentUserProvider)?.id;
    if (_cancelling || userId == null) return;
    setState(() => _cancelling = true);
    try {
      final confirmed = await AppDialogs.confirm(
        context: context,
        title: 'Cancel this event?',
        message: 'All issued tickets will be invalidated and registered attendees will be notified.',
        confirmLabel: 'Cancel event',
        destructive: true,
      );
      if (!confirmed || !mounted || ref.read(currentUserProvider)?.id != userId) return;
      await ref.read(eventRepositoryProvider).cancel(event.id);
      if (!mounted || ref.read(currentUserProvider)?.id != userId) return;
      ref.invalidate(eventDetailProvider(widget.eventId));
      ref.invalidate(myEventsProvider);
      context.showSuccess('Event cancelled.');
    } catch (error) {
      if (mounted && ref.read(currentUserProvider)?.id == userId) {
        context.showError(ErrorMessages.friendly(error));
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  Future<void> _share(AppEvent event, {required bool poster}) async {
    try {
      if (poster) {
        await ShareService().sharePoster(event);
      } else {
        await ShareService().shareEventLink(event, AppConfig.eventLink(event.id));
      }
    } catch (error) {
      if (mounted) context.showError(ErrorMessages.friendly(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventAsync = ref.watch(eventDetailProvider(widget.eventId));
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: eventAsync.when(
              loading: () => const EPSpinner(message: 'Loading event…'),
              error: (error, _) => EPErrorState(
                message: ErrorMessages.friendly(error),
                onRetry: () => ref.invalidate(eventDetailProvider(widget.eventId)),
                onBack: () => context.pop(),
              ),
              data: (event) => _content(context, event),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, AppEvent event) {
    final canEdit = event.status == EventStatus.draft || event.status == EventStatus.rejected;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        EPHeader(
          title: event.title,
          subtitle: '${event.status.label} · ${event.venue}',
          onBack: () => context.pop(),
        ),
        const SizedBox(height: 16),
        Align(alignment: Alignment.centerLeft, child: EPStatusBadge(status: event.status)),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, constraints) {
          final wideText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
          final columns = constraints.maxWidth < 330 || wideText ? 2 : 3;
          final width = (constraints.maxWidth - 8 * (columns - 1)) / columns;
          return Wrap(spacing: 8, runSpacing: 8, children: [
            SizedBox(width: width, child: EPMetricTile(value: '${event.registrationCount}', label: 'Registered')),
            SizedBox(width: width, child: EPMetricTile(value: '${event.seatsLeft < 0 ? 0 : event.seatsLeft}', label: 'Seats left')),
            SizedBox(width: width, child: EPMetricTile(value: '${event.checkedInCount}', label: 'Checked in')),
          ]);
        }),
        if (event.rejectionReason != null && event.status == EventStatus.rejected) ...[
          const SizedBox(height: 16),
          EPCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Rejection reason', style: AppTextStyles.label.copyWith(color: AppColors.error)),
            const SizedBox(height: 8),
            Text(event.rejectionReason!, style: AppTextStyles.bodyMedium),
          ])),
        ],
        const SizedBox(height: 24),
        _section('MANAGE'),
        _action(icon: Icons.edit_outlined, title: 'Edit event',
          subtitle: 'Title, description and contact', enabled: canEdit,
          unavailable: 'Only drafts and rejected events can be edited.',
          onTap: () => context.push(AppRoutes.editEventPath(event.id))),
        _action(icon: Icons.people_outline_rounded, title: 'Registrations & attendees',
          subtitle: 'Registrations and check-in status',
          onTap: () => context.push(AppRoutes.eventRegistrationsPath(event.id))),
        _action(icon: Icons.person_outline_rounded, title: 'Volunteers',
          subtitle: 'Assign people to check in attendees',
          onTap: () => context.push(AppRoutes.volunteersPath(event.id))),
        _action(icon: Icons.add_rounded, title: 'Request additional seats',
          subtitle: 'Request a capacity increase', enabled: event.isApproved && event.isFull,
          unavailable: 'Available when an approved event is full.',
          onTap: () => context.push(AppRoutes.seatRequestPath(event.id))),
        _action(icon: Icons.ios_share_rounded, title: 'Share poster',
          subtitle: 'Share the approved poster', enabled: event.isApproved && event.posterUrl != null,
          unavailable: 'An approved event with an uploaded poster is required.',
          onTap: () => _share(event, poster: true)),
        const SizedBox(height: 16),
        _section('REPORTS & SHARING'),
        _action(icon: Icons.bar_chart_rounded, title: 'Attendance report',
          subtitle: 'Registrations and check-in totals',
          onTap: () => context.push(AppRoutes.attendanceReportPath(event.id))),
        _action(icon: Icons.star_outline_rounded, title: 'View feedback',
          subtitle: 'Read attendee feedback',
          onTap: () => context.push(AppRoutes.organizerFeedbackPath(event.id))),
        _action(icon: Icons.link_rounded, title: 'Share event link',
          subtitle: 'Share event details', enabled: event.isApproved,
          unavailable: 'Only approved events can be shared.',
          onTap: () => _share(event, poster: false)),
        _action(icon: Icons.qr_code_scanner_rounded, title: 'Scan tickets',
          subtitle: 'Verify tickets at the entrance', enabled: event.isApproved,
          unavailable: 'Scanning is available for approved events.',
          onTap: () => context.push(AppRoutes.scannerPath(event.id))),
        if (event.posterUrl != null) ...[
          const SizedBox(height: 16),
          _section('POSTER'),
          ClipRRect(borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            child: PosterImage(url: event.posterUrl, height: 180)),
        ],
        const SizedBox(height: 20),
        Text(Formatters.dateRange(event.startTime, event.endTime), style: AppTextStyles.caption),
        if (event.status != EventStatus.cancelled) ...[
          const SizedBox(height: 16),
          EPDangerButton(label: 'Cancel event', isLoading: _cancelling,
            onPressed: _cancelling ? null : () => _cancelEvent(event)),
        ],
      ],
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(title, style: AppTextStyles.label.copyWith(letterSpacing: 1.2, color: AppColors.deepTeal)),
  );

  Widget _action({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool enabled = true,
    String? unavailable,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.65,
        child: EPListTile(icon: icon, title: title,
          subtitle: enabled ? subtitle : unavailable, onTap: enabled ? onTap : null),
      ),
    ),
  );
}
