import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/app_event.dart';
import '../../models/enums.dart';
import '../../models/ticket.dart';
import '../../routing/app_routes.dart';
import '../../widgets/ep/ep.dart';
import 'widgets/premium_target_widgets.dart';
import 'widgets/target_navigation.dart';

/// Screen 10. Status wording follows the actual ticket and event rather than
/// assuming every previously issued ticket is still valid.
class AlreadyRegisteredScreen extends ConsumerWidget {
  const AlreadyRegisteredScreen({
    super.key,
    required this.event,
    required this.ticket,
  });

  final AppEvent event;
  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usable = ticket.status == TicketStatus.valid && event.isApproved;
    final checkedIn = ticket.status == TicketStatus.used && event.isApproved;
    final status = usable ? 'Registered' : checkedIn ? 'Checked in' : 'Ticket unavailable';
    final message = usable
        ? 'Each person can register once for an event. Your ticket is ready.'
        : checkedIn
        ? 'Each person can register once for an event. This ticket has already been checked in.'
        : 'Each person can register once for an event. This ticket is no longer valid for entry.';

    return Scaffold(
      backgroundColor: AppColors.mist,
      body: TargetBackground(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  TargetReveal(
                    child: TargetHeader(
                      title: 'My registration',
                      onBack: () => targetBack(
                        context,
                        AppRoutes.eventDetailsPath(event.id),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TargetReveal(
                    index: 1,
                    child: Center(
                      child: TargetOrbit(
                        icon: usable || checkedIn
                            ? Icons.check_rounded
                            : Icons.info_outline_rounded,
                        highlighted: usable || checkedIn,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TargetReveal(
                    index: 2,
                    child: Column(
                      children: [
                        Text(
                          "You're already registered",
                          textAlign: TextAlign.center,
                          style: AppTextStyles.h1,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  TargetReveal(
                    index: 3,
                    child: TargetEventSummary(event: event, statusLabel: status),
                  ),
                  const SizedBox(height: 20),
                  TargetReveal(
                    index: 4,
                    child: EPPrimaryButton(
                      label: 'View my ticket',
                      trailingIcon: Icons.arrow_forward_rounded,
                      onPressed: () => context.push(
                        AppRoutes.ticketDetailPath(ticket.id),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TargetReveal(
                    index: 5,
                    child: EPOutlineButton(
                      label: 'Back to event',
                      onPressed: () => targetBack(
                        context,
                        AppRoutes.eventDetailsPath(event.id),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: EPBottomNav(
        items: epMainNavItems,
        currentIndex: 1,
        onTap: (index) => targetMainNavigation(context, ref, index),
      ),
    );
  }
}
