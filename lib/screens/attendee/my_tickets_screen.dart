import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../models/ticket.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/qr_ticket_view.dart';
import '../../widgets/ep/ep.dart';

class MyTicketsScreen extends ConsumerStatefulWidget {
  const MyTicketsScreen({super.key});

  @override
  ConsumerState<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends ConsumerState<MyTicketsScreen> {
  int _segment = 0;
  String? _selectedId;

  bool _isPast(Ticket ticket) {
    final date = ticket.eventDate;
    if (date == null) return false;
    final now = DateTime.now();
    return date.isBefore(DateTime(now.year, now.month, now.day));
  }

  @override
  Widget build(BuildContext context) {
    final tickets = ref.watch(myTicketsProvider);
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(myTicketsProvider);
                try {
                  await ref.read(myTicketsProvider.future);
                } catch (_) {
                  // The provider error state supplies a retry action.
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  Text('My tickets', style: AppTextStyles.h1),
                  const SizedBox(height: 20),
                  EPSegmentedControl(
                    options: const ['Upcoming', 'Past'],
                    selectedIndex: _segment,
                    onChanged: (index) => setState(() {
                      _segment = index;
                      _selectedId = null;
                    }),
                  ),
                  const SizedBox(height: 20),
                  tickets.when(
                    loading: () =>
                        const EPLoadingState(message: 'Loading your tickets…'),
                    error: (error, _) => EPErrorState(
                      message: ErrorMessages.friendly(error),
                      onRetry: () => ref.invalidate(myTicketsProvider),
                    ),
                    data: (all) {
                      final visible = all
                          .where((ticket) => _isPast(ticket) == (_segment == 1))
                          .toList();
                      if (visible.isEmpty) {
                        return EPEmptyState(
                          icon: Icons.confirmation_number_outlined,
                          title: _segment == 0
                              ? 'No upcoming tickets'
                              : 'No past tickets',
                          message: _segment == 0
                              ? 'Register for an event and your ticket will appear here.'
                              : 'Tickets for past events will appear here.',
                          actionLabel: _segment == 0 ? 'Go to home' : null,
                          onAction: _segment == 0
                              ? () =>
                                    ref
                                            .read(
                                              bottomNavIndexProvider.notifier,
                                            )
                                            .state =
                                        0
                              : null,
                        );
                      }
                      final selected = visible.firstWhere(
                        (ticket) => ticket.id == _selectedId,
                        orElse: () => visible.first,
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          QrTicketView(
                            ticket: selected,
                            attendeeName: user?.fullName,
                          ),
                          const SizedBox(height: AppDimensions.md),
                          EPTicketActions(ticket: selected),
                          const SizedBox(height: 10),
                          TextButton.icon(
                            onPressed: () => context.push(
                              AppRoutes.ticketDetailPath(selected.id),
                            ),
                            icon: const Icon(Icons.open_in_new_rounded),
                            label: const Text('Ticket details and feedback'),
                          ),
                          if (visible.length > 1) ...[
                            const SizedBox(height: 20),
                            Text('Your other tickets', style: AppTextStyles.h2),
                            const SizedBox(height: 10),
                            for (final ticket in visible.where(
                              (ticket) => ticket.id != selected.id,
                            )) ...[
                              EPCard(
                                onTap: () =>
                                    setState(() => _selectedId = ticket.id),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.confirmation_number_outlined,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            ticket.eventTitle ?? 'Event',
                                            style: AppTextStyles.title,
                                          ),
                                          Text(
                                            Formatters.date(ticket.eventDate),
                                            style: AppTextStyles.caption,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right_rounded),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                          ],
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
