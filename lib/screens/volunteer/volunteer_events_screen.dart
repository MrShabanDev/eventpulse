import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/ep/ep.dart';

/// Only assigned events are presented; verification remains server-side.
class VolunteerEventsScreen extends ConsumerWidget {
  const VolunteerEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignments = ref.watch(myAssignmentsProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(myAssignmentsProvider);
                try {
                  await ref.read(myAssignmentsProvider.future);
                } catch (_) {
                  // The error view below offers retry.
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  const EPHeader(title: 'Scan tickets', subtitle: 'Assigned events only'),
                  const SizedBox(height: 16),
                  assignments.when(
                    loading: () => const EPLoadingState(message: 'Loading assignments…'),
                    error: (error, _) => EPErrorState(
                      message: ErrorMessages.friendly(error),
                      onRetry: () => ref.invalidate(myAssignmentsProvider),
                    ),
                    data: (values) {
                      if (values.isEmpty) {
                        return EPEmptyState(
                          icon: Icons.calendar_today_outlined,
                          title: 'No assigned events',
                          message: 'An organizer assigns volunteers to events. Your assigned events will appear here.',
                          actionLabel: 'Refresh',
                          onAction: () => ref.invalidate(myAssignmentsProvider),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final assignment in values) ...[
                            EPCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (assignment.eventDate != null)
                                        EPDateTile(date: assignment.eventDate!)
                                      else
                                        const Icon(Icons.event_outlined, size: 48, color: AppColors.teal),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(assignment.eventTitle ?? 'Event', style: AppTextStyles.title),
                                            Text(Formatters.date(assignment.eventDate), style: AppTextStyles.caption),
                                          ],
                                        ),
                                      ),
                                      EPPill.approved('Assigned'),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  EPPrimaryButton(
                                    label: 'Start scanning',
                                    trailingIcon: Icons.arrow_forward_rounded,
                                    onPressed: () => context.push(AppRoutes.scannerPath(assignment.eventId)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          EPListTile(
                            icon: Icons.shield_outlined,
                            title: 'Assigned events only',
                            subtitle: 'You can scan tickets only for events you are assigned to.',
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
