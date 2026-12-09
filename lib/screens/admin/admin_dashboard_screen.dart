import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/ep/ep.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingReviewProvider);
    final seats = ref.watch(pendingSeatRequestsProvider);
    final reports = ref.watch(openReportsProvider);

    void refresh() {
      ref.invalidate(pendingReviewProvider);
      ref.invalidate(pendingSeatRequestsProvider);
      ref.invalidate(openReportsProvider);
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: () async {
                refresh();
                try {
                  await Future.wait([
                    ref.read(pendingReviewProvider.future),
                    ref.read(pendingSeatRequestsProvider.future),
                    ref.read(openReportsProvider.future),
                  ]);
                } catch (_) {
                  // Individual indicators below keep failures visible.
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  EPHeader(title: 'Admin', subtitle: 'Platform overview', trailing: EPPill.approved('Admin')),
                  const SizedBox(height: 16),
                  LayoutBuilder(builder: (context, constraints) {
                    final width = (constraints.maxWidth - 16) / 3;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SizedBox(
                          width: width,
                          child: EPMetricTile(
                            value: pending.valueOrNull?.length.toString() ?? '—',
                            label: 'Pending events',
                            onTap: () => context.push(AppRoutes.eventReview),
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: EPMetricTile(
                            value: seats.valueOrNull?.length.toString() ?? '—',
                            label: 'Seat requests',
                            onTap: () => context.push(AppRoutes.adminSeatRequests),
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: EPMetricTile(
                            value: reports.valueOrNull?.length.toString() ?? '—',
                            label: 'Reports',
                            onTap: () => context.push(AppRoutes.adminReports),
                          ),
                        ),
                      ],
                    );
                  }),
                  if (pending.hasError || seats.hasError || reports.hasError)
                    TextButton.icon(
                      onPressed: refresh,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Some counts could not be loaded. Try again.'),
                    ),
                  const SizedBox(height: 24),
                  Text('NEEDS ATTENTION', style: AppTextStyles.label.copyWith(letterSpacing: 1.2, color: AppColors.deepTeal)),
                  const SizedBox(height: 10),
                  EPListTile(icon: Icons.event_note_outlined, title: 'Review queue', subtitle: 'Events waiting for a decision', onTap: () => context.push(AppRoutes.eventReview)),
                  const SizedBox(height: 10),
                  EPListTile(icon: Icons.people_outline_rounded, title: 'Seat requests', subtitle: 'Additional seats to approve', onTap: () => context.push(AppRoutes.adminSeatRequests)),
                  const SizedBox(height: 10),
                  EPListTile(icon: Icons.flag_outlined, title: 'Reported events', subtitle: 'Reports to review', onTap: () => context.push(AppRoutes.adminReports)),
                  const SizedBox(height: 10),
                  EPListTile(icon: Icons.tune_rounded, title: 'Categories', subtitle: 'Active categories for attendees', onTap: () => context.push(AppRoutes.adminCategories)),
                  const SizedBox(height: 24),
                  Text('PLATFORM TOOLS', style: AppTextStyles.label.copyWith(letterSpacing: 1.2, color: AppColors.deepTeal)),
                  const SizedBox(height: 10),
                  EPListTile(icon: Icons.people_outline_rounded, title: 'Users', subtitle: 'Search and manage accounts', onTap: () => context.push(AppRoutes.adminUsers)),
                  const SizedBox(height: 10),
                  EPListTile(icon: Icons.settings_outlined, title: 'Platform settings', subtitle: 'Approved configurable settings', onTap: () => context.push(AppRoutes.adminSettings)),
                  const SizedBox(height: 10),
                  EPListTile(icon: Icons.history_rounded, title: 'Audit log', subtitle: 'Administrative activity records', onTap: () => context.push(AppRoutes.auditLog)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
