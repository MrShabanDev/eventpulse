import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_scaffold.dart';
import '../../widgets/common/section_header.dart';

/// Protected admin hub (FR-ADM-01).
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingReview = ref.watch(pendingReviewProvider);
    final seatRequests = ref.watch(pendingSeatRequestsProvider);
    final reports = ref.watch(openReportsProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(pendingReviewProvider);
          ref.invalidate(pendingSeatRequestsProvider);
          ref.invalidate(openReportsProvider);
        },
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(
              child: GradientHeader(
                greeting: 'Platform control',
                subtitle: 'Admin Dashboard',
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppDimensions.lg),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _tile(
                    context,
                    icon: Icons.rate_review_rounded,
                    title: 'Event review queue',
                    subtitle: pendingReview.maybeWhen(
                      data: (list) => '${list.length} awaiting decision',
                      orElse: () => 'Events awaiting approval',
                    ),
                    route: AppRoutes.eventReview,
                  ),
                  _tile(
                    context,
                    icon: Icons.people_rounded,
                    title: 'Users',
                    subtitle: 'Search and manage accounts',
                    route: AppRoutes.adminUsers,
                  ),
                  _tile(
                    context,
                    icon: Icons.category_rounded,
                    title: 'Categories',
                    subtitle: 'Create, rename, activate/deactivate',
                    route: AppRoutes.adminCategories,
                  ),
                  _tile(
                    context,
                    icon: Icons.event_seat_rounded,
                    title: 'Additional-seat requests',
                    subtitle: seatRequests.maybeWhen(
                      data: (list) => '${list.length} pending',
                      orElse: () => 'Approve or reject seat requests',
                    ),
                    route: AppRoutes.adminSeatRequests,
                  ),
                  _tile(
                    context,
                    icon: Icons.flag_rounded,
                    title: 'Reported events',
                    subtitle: reports.maybeWhen(
                      data: (list) => '${list.length} open reports',
                      orElse: () => 'Review user reports',
                    ),
                    route: AppRoutes.adminReports,
                  ),
                  _tile(
                    context,
                    icon: Icons.settings_rounded,
                    title: 'Platform settings',
                    subtitle: 'Approved configurable settings',
                    route: AppRoutes.adminSettings,
                  ),
                  _tile(
                    context,
                    icon: Icons.history_rounded,
                    title: 'Audit log',
                    subtitle: 'Administrative activity records',
                    route: AppRoutes.auditLog,
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String route,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.md),
      child: AppCard(
        onTap: () => context.push(route),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const HSpace(AppDimensions.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.title),
                  Text(subtitle, style: AppTextStyles.bodySmall),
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
