import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Authorized attendee list (FR-RPT-03, BR-14).
class EventRegistrationsScreen extends ConsumerWidget {
  const EventRegistrationsScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registrations')),
      body: FutureBuilder(
        future: ref
            .read(registrationRepositoryProvider)
            .registrationsForEvent(eventId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading registrations…');
          }
          if (snapshot.hasError) {
            return ErrorState(
              message: ErrorMessages.friendly(snapshot.error!),
            );
          }
          final registrations = snapshot.data ?? [];
          if (registrations.isEmpty) {
            return const EmptyState(
              title: 'No registrations yet',
              message: 'Attendees who register will appear here.',
              icon: Icons.people_outline_rounded,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.lg),
            itemCount: registrations.length,
            separatorBuilder: (_, __) => const VSpace(AppDimensions.md),
            itemBuilder: (context, i) {
              final reg = registrations[i];
              return AppCard(
                child: Row(
                  children: [
                    AvatarWidget(name: reg.attendeeName ?? '?'),
                    const HSpace(AppDimensions.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reg.attendeeName ?? 'Attendee',
                            style: AppTextStyles.title,
                          ),
                          Text(
                            reg.attendeeEmail ?? '',
                            style: AppTextStyles.bodySmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            reg.ticketCode == null
                                ? 'No ticket'
                                : 'Ticket: ${reg.ticketCode}',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimensions.md,
                        vertical: AppDimensions.xs,
                      ),
                      decoration: BoxDecoration(
                        color: reg.checkedIn
                            ? AppColors.successSoft
                            : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusFull,
                        ),
                      ),
                      child: Text(
                        reg.checkedIn ? 'Checked in' : 'Registered',
                        style: AppTextStyles.caption.copyWith(
                          color: reg.checkedIn
                              ? AppColors.success
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
