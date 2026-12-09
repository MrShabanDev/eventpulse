import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_text_styles.dart';
import '../../core/utils/result.dart';
import '../../models/enums.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/ep/ep.dart';

/// Organizer dashboard: all counts and status filters use the returned rows.
class OrganizerEventsScreen extends ConsumerStatefulWidget {
  const OrganizerEventsScreen({super.key});

  @override
  ConsumerState<OrganizerEventsScreen> createState() => _OrganizerEventsScreenState();
}

class _OrganizerEventsScreenState extends ConsumerState<OrganizerEventsScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(myEventsProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(myEventsProvider);
                try {
                  await ref.read(myEventsProvider.future);
                } catch (_) {
                  // The error view below offers retry.
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  EPHeader(
                    title: 'My events',
                    trailing: EPMintButton(
                      label: 'New event',
                      icon: Icons.add_rounded,
                      fullWidth: false,
                      onPressed: () => context.push(AppRoutes.createEvent),
                    ),
                  ),
                  const SizedBox(height: 20),
                  EPSegmentedControl(
                    options: const ['All', 'Draft', 'Pending', 'Approved'],
                    selectedIndex: _filter,
                    onChanged: (value) => setState(() => _filter = value),
                  ),
                  const SizedBox(height: 16),
                  events.when(
                    loading: () => const EPLoadingState(message: 'Loading your events…'),
                    error: (error, _) => EPErrorState(
                      message: ErrorMessages.friendly(error),
                      onRetry: () => ref.invalidate(myEventsProvider),
                    ),
                    data: (values) {
                      final pending = values.where((e) => e.status == EventStatus.pendingReview).length;
                      final approved = values.where((e) => e.status == EventStatus.approved).length;
                      final filtered = values.where((event) => switch (_filter) {
                        1 => event.status == EventStatus.draft,
                        2 => event.status == EventStatus.pendingReview,
                        3 => event.status == EventStatus.approved,
                        _ => true,
                      }).toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LayoutBuilder(builder: (context, constraints) {
                            final width = (constraints.maxWidth - 16) / 3;
                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                SizedBox(width: width, child: EPMetricTile(value: '${values.length}', label: 'Events')),
                                SizedBox(width: width, child: EPMetricTile(value: '$pending', label: 'Pending')),
                                SizedBox(width: width, child: EPMetricTile(value: '$approved', label: 'Approved')),
                              ],
                            );
                          }),
                          const SizedBox(height: 16),
                          if (filtered.isEmpty)
                            EPEmptyState(
                              title: values.isEmpty ? 'No events yet' : 'No events in this view',
                              message: values.isEmpty
                                  ? 'Create an event draft and submit it for review.'
                                  : 'Choose another status to see your events.',
                              icon: Icons.event_outlined,
                              actionLabel: values.isEmpty ? 'Create event' : 'Show all',
                              onAction: values.isEmpty
                                  ? () => context.push(AppRoutes.createEvent)
                                  : () => setState(() => _filter = 0),
                            )
                          else
                            for (final event in filtered) ...[
                              EPEventCard(
                                event: event,
                                status: EPStatusBadge(status: event.status),
                                onTap: () => context.push(AppRoutes.eventManagePath(event.id)),
                              ),
                              const SizedBox(height: 10),
                            ],
                          if (values.isNotEmpty && filtered.isEmpty)
                            Text('Rejected and cancelled events are available under All.', style: AppTextStyles.caption),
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
