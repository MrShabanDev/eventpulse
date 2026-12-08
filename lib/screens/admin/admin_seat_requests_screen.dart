import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Additional-seat decisions (FR-SEA-05..08, UC-04).
/// Approval updates capacity server-side; rejection leaves it unchanged.
class AdminSeatRequestsScreen extends ConsumerWidget {
  const AdminSeatRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(pendingSeatRequestsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Seat requests')),
      body: requestsAsync.when(
        data: (requests) {
          if (requests.isEmpty) {
            return const EmptyState(
              title: 'No pending requests',
              message: 'Organizer seat requests will appear here.',
              icon: Icons.event_seat_outlined,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.lg),
            itemCount: requests.length,
            separatorBuilder: (_, __) => const VSpace(AppDimensions.md),
            itemBuilder: (context, i) {
              final request = requests[i];
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.eventTitle ?? 'Event',
                      style: AppTextStyles.title,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '+${request.quantity} seats · '
                      '${Formatters.relative(request.createdAt)}',
                      style: AppTextStyles.bodySmall,
                    ),
                    const VSpace(AppDimensions.sm),
                    Text(request.reason, style: AppTextStyles.bodyMedium),
                    const VSpace(AppDimensions.md),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Reject',
                            variant: AppButtonVariant.outline,
                            onPressed: () async {
                              try {
                                await ref
                                    .read(adminRepositoryProvider)
                                    .decideSeatRequest(
                                      requestId: request.id,
                                      approved: false,
                                    );
                                ref.invalidate(pendingSeatRequestsProvider);
                                if (context.mounted) {
                                  context.showSuccess(
                                    'Request rejected. Capacity unchanged.',
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  context.showError(
                                    ErrorMessages.friendly(e),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                        const HSpace(AppDimensions.md),
                        Expanded(
                          child: AppButton(
                            label: 'Approve',
                            onPressed: () async {
                              try {
                                await ref
                                    .read(adminRepositoryProvider)
                                    .decideSeatRequest(
                                      requestId: request.id,
                                      approved: true,
                                    );
                                ref.invalidate(pendingSeatRequestsProvider);
                                if (context.mounted) {
                                  context.showSuccess(
                                    'Approved. Capacity updated.',
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  context.showError(
                                    ErrorMessages.friendly(e),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: ErrorMessages.friendly(e)),
      ),
    );
  }
}
