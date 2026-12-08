import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_scaffold.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Assigned events only (FR-VOL-03, IF-UI-02). Scanning-only access —
/// no editing, capacity, reports or admin functions (FR-VOL-04).
class VolunteerEventsScreen extends ConsumerWidget {
  const VolunteerEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignmentsAsync = ref.watch(myAssignmentsProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(myAssignmentsProvider),
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(
              child: GradientHeader(
                greeting: 'Ticket scanning',
                subtitle: 'Assigned Events',
              ),
            ),
            assignmentsAsync.when(
              data: (assignments) {
                if (assignments.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: EmptyState(
                      title: 'No assignments yet',
                      message:
                          'An organizer must assign you to an event before you can scan tickets.',
                      icon: Icons.assignment_outlined,
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  sliver: SliverList.separated(
                    itemCount: assignments.length,
                    separatorBuilder: (_, __) =>
                        const VSpace(AppDimensions.md),
                    itemBuilder: (context, i) {
                      final a = assignments[i];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.eventTitle ?? 'Event',
                              style: AppTextStyles.title,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              Formatters.date(a.eventDate),
                              style: AppTextStyles.bodySmall,
                            ),
                            const VSpace(AppDimensions.md),
                            AppButton(
                              label: 'Open scanner',
                              icon: Icons.qr_code_scanner_rounded,
                              onPressed: () => context.push(
                                AppRoutes.scannerPath(a.eventId),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(
                child: LoadingState(message: 'Loading assignments…'),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: ErrorState(
                  message: ErrorMessages.friendly(e),
                  onRetry: () => ref.invalidate(myAssignmentsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
