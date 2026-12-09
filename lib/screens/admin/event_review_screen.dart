import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/utils/result.dart';
import '../../models/enums.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/event_card.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Review queue and status-filtered event list (FR-ADM-02, UC-02).
class EventReviewScreen extends ConsumerStatefulWidget {
  const EventReviewScreen({super.key});

  @override
  ConsumerState<EventReviewScreen> createState() => _EventReviewScreenState();
}

class _EventReviewScreenState extends ConsumerState<EventReviewScreen> {
  EventStatus _status = EventStatus.pendingReview;

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(reviewEventsProvider(_status));
    return Scaffold(
      appBar: AppBar(title: const Text('Event review')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.lg, vertical: AppDimensions.sm),
            child: Row(
              children: EventStatus.values.map((status) => Padding(
                padding: const EdgeInsets.only(right: AppDimensions.sm),
                child: ChoiceChip(
                  label: Text(status.label),
                  selected: status == _status,
                  onSelected: (_) => setState(() => _status = status),
                ),
              )).toList(),
            ),
          ),
          Expanded(
            child: eventsAsync.when(
              data: (events) {
                if (events.isEmpty) {
                  return EmptyState(
                    title: _status == EventStatus.pendingReview ? 'Queue is clear' : 'No ${_status.label.toLowerCase()} events',
                    message: _status == EventStatus.pendingReview
                        ? 'No events are waiting for review.'
                        : 'Events with this status will appear here.',
                    icon: Icons.event_note_rounded,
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
                      onTap: () => context.push(AppRoutes.eventReviewDetailPath(event.id)),
                    );
                  },
                );
              },
              loading: () => const LoadingState(message: 'Loading events…'),
              error: (e, _) => ErrorState(
                message: ErrorMessages.friendly(e),
                onRetry: () => ref.invalidate(reviewEventsProvider(_status)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
