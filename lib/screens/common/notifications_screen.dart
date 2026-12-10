import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../models/app_notification.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/ep/ep.dart';

/// Live, account-scoped notifications. The unread filter is local to this
/// screen; mark-read operations are saved in Supabase and errors remain visible.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  int _segment = 0;
  bool _marking = false;
  final Set<String> _opening = {};

  Future<void> _markAll() async {
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null || _marking) return;
    setState(() => _marking = true);
    try {
      await ref.read(notificationRepositoryProvider).markAllRead(userId);
      if (!mounted) return;
      if (ref.read(currentUserProvider)?.id != userId) return;
      ref.invalidate(notificationsProvider);
    } catch (e) {
      if (!mounted) return;
      if (ref.read(currentUserProvider)?.id != userId) return;
      context.showError(ErrorMessages.friendly(e));
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  Future<void> _open(AppNotification notification) async {
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null || notification.userId != userId || _opening.contains(notification.id)) return;
    setState(() => _opening.add(notification.id));
    try {
      if (!notification.isRead) {
        await ref.read(notificationRepositoryProvider).markRead(notification.id);
        if (!mounted) return;
        if (ref.read(currentUserProvider)?.id != userId) return;
        ref.invalidate(notificationsProvider);
      }
      if (!mounted) return;
      if (ref.read(currentUserProvider)?.id != userId) return;
      if (notification.relatedEventId != null) {
        context.push(AppRoutes.eventDetailsPath(notification.relatedEventId!));
      }
    } catch (e) {
      if (!mounted) return;
      if (ref.read(currentUserProvider)?.id != userId) return;
      context.showError(ErrorMessages.friendly(e));
    } finally {
      if (mounted) setState(() => _opening.remove(notification.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: notifications.when(
              loading: () => const EPLoadingState(message: 'Loading notifications…'),
              error: (e, _) => EPErrorState(message: ErrorMessages.friendly(e), onRetry: () => ref.invalidate(notificationsProvider)),
              data: (all) {
                final unread = all.where((n) => !n.isRead).length;
                final visible = _segment == 0 ? all : all.where((n) => !n.isRead).toList();
                final now = DateTime.now();
                bool isToday(AppNotification n) => n.createdAt != null &&
                    DateUtils.isSameDay(n.createdAt!.toLocal(), now);
                final today = visible.where(isToday).toList();
                final earlier = visible.where((n) => !isToday(n)).toList();
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(notificationsProvider);
                    try { await ref.read(notificationsProvider.future); } catch (_) {}
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    children: [
                      EPHeader(
                        title: 'Notifications',
                        trailing: TextButton(onPressed: _marking || unread == 0 ? null : _markAll,
                          child: Text(_marking ? 'Saving…' : 'Mark all read')),
                      ),
                      const SizedBox(height: 16),
                      EPSegmentedControl(options: ['All', 'Unread · $unread'], selectedIndex: _segment,
                        onChanged: (value) => setState(() => _segment = value)),
                      const SizedBox(height: 20),
                      if (visible.isEmpty)
                        EPEmptyState(
                          icon: Icons.notifications_none_rounded,
                          title: _segment == 1 ? 'All caught up' : 'No notifications yet',
                          message: _segment == 1
                              ? 'You have no unread notifications.'
                              : 'Updates about your events will appear here.',
                          actionLabel: _segment == 1 ? 'Show all' : 'Browse events',
                          onAction: _segment == 1
                              ? () => setState(() => _segment = 0)
                              : () {
                                  ref.read(bottomNavIndexProvider.notifier).state = 0;
                                  context.go(AppRoutes.home);
                                },
                        )
                      else ...[
                        if (today.isNotEmpty) ..._section('TODAY', today, now),
                        if (earlier.isNotEmpty) ..._section('EARLIER', earlier, now),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _section(String title, List<AppNotification> rows, DateTime now) => [
    Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Text(title, style: AppTextStyles.label.copyWith(letterSpacing: 1.2)),
    ),
    for (final notification in rows) ...[
      Stack(children: [
        EPCard(
          onTap: _opening.contains(notification.id) ? null : () => _open(notification),
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: notification.type == NotificationType.eventCancelled
                    ? AppColors.deepTeal
                    : notification.isRead ? AppColors.surfaceMuted : AppColors.mint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _icon(notification.type),
                color: notification.type == NotificationType.eventCancelled
                    ? AppColors.white : AppColors.deepTeal,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(notification.title, style: AppTextStyles.title),
              const SizedBox(height: 3),
              Text(notification.body, style: AppTextStyles.bodyMedium),
              const SizedBox(height: 4),
              Text(Formatters.notificationTime(notification.createdAt, now: now), style: AppTextStyles.caption),
            ])),
            if (!notification.isRead) ...[
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: CircleAvatar(radius: 4, backgroundColor: AppColors.emerald),
              ),
            ],
          ]),
        ),
        if (!notification.isRead)
          Positioned(
            top: 12, bottom: 12, left: 0,
            child: IgnorePointer(child: Container(
              width: 4,
              decoration: const BoxDecoration(
                color: AppColors.teal,
                borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
              ),
            )),
          ),
      ]),
      const SizedBox(height: 10),
    ],
  ];

  IconData _icon(NotificationType type) => switch (type) {
    NotificationType.registrationConfirmed => Icons.check_rounded,
    NotificationType.eventCancelled => Icons.close_rounded,
    NotificationType.eventReminder => Icons.schedule_rounded,
    NotificationType.eventUpdated => Icons.event_outlined,
    NotificationType.reviewDecision => Icons.fact_check_outlined,
    NotificationType.seatRequestDecision => Icons.event_seat_outlined,
    NotificationType.general => Icons.notifications_none_rounded,
  };
}
