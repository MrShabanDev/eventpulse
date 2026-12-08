import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/rating_stars.dart';
import '../../widgets/common/section_header.dart';

/// Organizer feedback view for own events (FR-FBK-04).
class OrganizerFeedbackScreen extends ConsumerWidget {
  const OrganizerFeedbackScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Event feedback')),
      body: FutureBuilder(
        future: ref.read(feedbackRepositoryProvider).forEvent(eventId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading feedback…');
          }
          if (snapshot.hasError) {
            return ErrorState(
              message: ErrorMessages.friendly(snapshot.error!),
            );
          }
          final feedback = snapshot.data ?? [];
          if (feedback.isEmpty) {
            return const EmptyState(
              title: 'No feedback yet',
              message: 'Attendee ratings and comments will appear here.',
              icon: Icons.star_border_rounded,
            );
          }
          final avg = feedback.fold<double>(0, (s, f) => s + f.rating) /
              feedback.length;
          return ListView(
            padding: const EdgeInsets.all(AppDimensions.lg),
            children: [
              AppCard(
                child: Row(
                  children: [
                    RatingDisplay(average: avg, count: feedback.length),
                    const Spacer(),
                    Text(
                      '${feedback.length} responses',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              const VSpace(AppDimensions.lg),
              for (final f in feedback)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.md),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AvatarWidget(name: f.attendeeName ?? '?', radius: 18),
                            const HSpace(AppDimensions.sm),
                            Expanded(
                              child: Text(
                                f.attendeeName ?? 'Attendee',
                                style: AppTextStyles.title,
                              ),
                            ),
                            Text(
                              Formatters.relative(f.createdAt),
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                        const VSpace(AppDimensions.sm),
                        Row(
                          children: List.generate(
                            5,
                            (i) => Icon(
                              i < f.rating
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 18,
                              color: i < f.rating
                                  ? const Color(0xFFF59E0B)
                                  : Colors.grey,
                            ),
                          ),
                        ),
                        if (f.comment != null && f.comment!.isNotEmpty) ...[
                          const VSpace(AppDimensions.sm),
                          Text(f.comment!, style: AppTextStyles.bodyMedium),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
