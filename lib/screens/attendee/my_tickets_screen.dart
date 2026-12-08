import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_scaffold.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// My QR tickets (FR-REG-11, FR-TKT-03).
class MyTicketsScreen extends ConsumerWidget {
  const MyTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(myTicketsProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(myTicketsProvider),
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(
              child: GradientHeader(
                greeting: 'Your passes',
                subtitle: 'My Tickets',
              ),
            ),
            ticketsAsync.when(
              data: (tickets) {
                if (tickets.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: EmptyState(
                      title: 'No tickets yet',
                      message:
                          'Register for an event and your QR ticket will appear here.',
                      icon: Icons.confirmation_number_outlined,
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  sliver: SliverList.separated(
                    itemCount: tickets.length,
                    separatorBuilder: (_, __) =>
                        const VSpace(AppDimensions.md),
                    itemBuilder: (context, i) {
                      final ticket = tickets[i];
                      return AppCard(
                        onTap: () => context.push(
                          AppRoutes.ticketDetailPath(ticket.id),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: ticket.isUsed
                                    ? const Color(0xFFE6F7F0)
                                    : const Color(0xFFEEEBFF),
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusMd,
                                ),
                              ),
                              child: Icon(
                                ticket.isUsed
                                    ? Icons.check_circle_rounded
                                    : Icons.qr_code_rounded,
                                color: ticket.isUsed
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFF5B4BDB),
                              ),
                            ),
                            const HSpace(AppDimensions.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ticket.eventTitle ?? 'Event',
                                    style: AppTextStyles.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    Formatters.date(ticket.eventDate),
                                    style: AppTextStyles.bodySmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    ticket.isUsed
                                        ? 'Checked in'
                                        : 'Tap to view QR code',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => const SliverToBoxAdapter(
                child: LoadingState(message: 'Loading tickets…'),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: ErrorState(
                  message: ErrorMessages.friendly(e),
                  onRetry: () => ref.invalidate(myTicketsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
