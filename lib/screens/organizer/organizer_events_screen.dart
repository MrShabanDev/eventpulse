import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_scaffold.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/event_card.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Organizer event list (FR-EVT-05/06).
class OrganizerEventsScreen extends ConsumerWidget {
  const OrganizerEventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(myEventsProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(myEventsProvider),
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(
              child: GradientHeader(
                greeting: 'Manage your events',
                subtitle: 'My Events',
              ),
            ),
            eventsAsync.when(
              data: (events) {
                if (events.isEmpty) {
                  return SliverToBoxAdapter(
                    child: EmptyState(
                      title: 'No events yet',
                      message:
                          'Create your first event draft and submit it for admin approval.',
                      icon: Icons.event_outlined,
                      action: AppButton(
                        label: 'Create event',
                        icon: Icons.add_rounded,
                        onPressed: () =>
                            context.push(AppRoutes.createEvent),
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  sliver: SliverList.separated(
                    itemCount: events.length,
                    separatorBuilder: (_, __) =>
                        const VSpace(AppDimensions.lg),
                    itemBuilder: (context, i) {
                      final event = events[i];
                      return EventCard(
                        event: event,
                        showStatus: true,
                        onTap: () => context.push(
                          AppRoutes.eventManagePath(event.id),
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(
                child: LoadingState(message: 'Loading your events…'),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: ErrorState(
                  message: ErrorMessages.friendly(e),
                  onRetry: () => ref.invalidate(myEventsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
