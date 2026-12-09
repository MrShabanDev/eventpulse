import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Additional-seat decisions (FR-SEA-05..08, UC-04).
/// Approval updates capacity server-side; rejection leaves it unchanged.
class AdminSeatRequestsScreen extends ConsumerStatefulWidget {
  const AdminSeatRequestsScreen({super.key});

  @override
  ConsumerState<AdminSeatRequestsScreen> createState() => _AdminSeatRequestsScreenState();
}

class _AdminSeatRequestsScreenState extends ConsumerState<AdminSeatRequestsScreen> {
  final Set<String> _busy = {};

  Future<void> _decide(String requestId, bool approved) async {
    final userId = ref.read(currentUserProvider)?.id;
    if (_busy.contains(requestId) || userId == null) return;
    final repository = ref.read(adminRepositoryProvider);
    setState(() => _busy.add(requestId));
    try {
      await repository.decideSeatRequest(requestId: requestId, approved: approved);
      if (!mounted || ref.read(currentUserProvider)?.id != userId) return;
      ref.invalidate(pendingSeatRequestsProvider);
      context.showSuccess(approved ? 'Approved. Capacity updated.' : 'Request rejected. Capacity unchanged.');
    } catch (e) {
      if (mounted && ref.read(currentUserProvider)?.id == userId) context.showError(ErrorMessages.friendly(e));
    } finally {
      if (mounted) setState(() => _busy.remove(requestId));
    }
  }

  @override
  Widget build(BuildContext context) {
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
                            isLoading: _busy.contains(request.id),
                            onPressed: () => _decide(request.id, false),
                          ),
                        ),
                        const HSpace(AppDimensions.md),
                        Expanded(
                          child: AppButton(
                            label: 'Approve',
                            isLoading: _busy.contains(request.id),
                            onPressed: () => _decide(request.id, true),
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
