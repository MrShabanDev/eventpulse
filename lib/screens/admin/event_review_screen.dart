import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/event_card.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Pending event review queue (FR-ADM-02, UC-02).
class EventReviewScreen extends ConsumerWidget {
  const EventReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(pendingReviewProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Event review')),
      body: queue.when(
        data: (events) {
          if (events.isEmpty) {
            return const EmptyState(
              title: 'Queue is clear',
              message: 'No events are waiting for review.',
              icon: Icons.check_circle_outline_rounded,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.lg),
            itemCount: events.length,
            separatorBuilder: (_, __) => const VSpace(AppDimensions.lg),
            itemBuilder: (context, i) {
              final event = events[i];
              return EventCard(
                event: event,
                showStatus: true,
                onTap: () => context.push(
                  AppRoutes.eventReviewDetailPath(event.id),
                ),
              );
            },
          );
        },
        loading: () => const LoadingState(message: 'Loading queue…'),
        error: (e, _) => ErrorState(
          message: ErrorMessages.friendly(e),
          onRetry: () => ref.invalidate(pendingReviewProvider),
        ),
      ),
    );
  }
}
