import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// In-app notification list (FR-NTF-07). Push copies arrive via FCM;
/// these rows are the durable record.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              if (user == null) return;
              try {
                await ref.read(notificationRepositoryProvider).markAllRead(user.id);
                ref.invalidate(notificationsProvider);
              } catch (e) {
                if (context.mounted) context.showError(ErrorMessages.friendly(e));
              }
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return const EmptyState(
              title: 'No notifications',
              message:
                  'Registration confirmations, reminders and updates will appear here.',
              icon: Icons.notifications_outlined,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.lg),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const VSpace(AppDimensions.md),
            itemBuilder: (context, i) {
              final notification = notifications[i];
              return AppCard(
                onTap: () async {
                  try {
                    await ref.read(notificationRepositoryProvider).markRead(notification.id);
                    ref.invalidate(notificationsProvider);
                  } catch (e) {
                    if (context.mounted) context.showError(ErrorMessages.friendly(e));
                    return;
                  }
                  if (notification.relatedEventId != null &&
                      context.mounted) {
                    context.push(
                      AppRoutes.eventDetailsPath(
                        notification.relatedEventId!,
                      ),
                    );
                  }
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: notification.isRead
                            ? AppColors.surfaceMuted
                            : AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMd,
                        ),
                      ),
                      child: Icon(
                        notification.isRead
                            ? Icons.notifications_outlined
                            : Icons.notifications_rounded,
                        color: notification.isRead
                            ? AppColors.textHint
                            : AppColors.primary,
                      ),
                    ),
                    const HSpace(AppDimensions.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            notification.title,
                            style: AppTextStyles.title.copyWith(
                              fontWeight: notification.isRead
                                  ? FontWeight.w400
                                  : FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            notification.body,
                            style: AppTextStyles.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Formatters.relative(notification.createdAt),
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    if (!notification.isRead)
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: ErrorMessages.friendly(e), onRetry: () => ref.invalidate(notificationsProvider)),
      ),
    );
  }
}
