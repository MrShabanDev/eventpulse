import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../widgets/ep/ep_bottom_nav.dart';
import '../admin/admin_dashboard_screen.dart';
import '../attendee/home_screen.dart';
import '../attendee/my_tickets_screen.dart';
import '../common/notifications_screen.dart';
import '../common/profile_screen.dart';
import '../organizer/organizer_events_screen.dart';
import '../volunteer/volunteer_events_screen.dart';

/// One four-tab dock for every role. Role-specific dashboards are available
/// from Profile; each dock tab has the same destination, label and icon.
class RoleShell extends ConsumerWidget {
  const RoleShell({super.key});

  static const _items = <EPBottomNavItem>[
    EPBottomNavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Discover',
    ),
    EPBottomNavItem(
      icon: Icons.confirmation_number_outlined,
      selectedIcon: Icons.confirmation_number_rounded,
      label: 'Tickets',
    ),
    EPBottomNavItem(
      icon: Icons.notifications_none_rounded,
      selectedIcon: Icons.notifications_rounded,
      label: 'Notifications',
    ),
    EPBottomNavItem(
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).role ?? UserRole.attendee;
    final navIndex = ref.watch(bottomNavIndexProvider).clamp(-2, 3).toInt();
    final index = role == UserRole.attendee && navIndex == -1 ? 0 : navIndex;
    final Widget roleHome = switch (role) {
      UserRole.attendee => const HomeScreen(),
      UserRole.organizer => const OrganizerEventsScreen(),
      UserRole.volunteer => const VolunteerEventsScreen(),
      UserRole.admin => const AdminDashboardScreen(),
    };
    final tabs = <Widget>[
      const HomeScreen(),
      const MyTicketsScreen(),
      const NotificationsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: MediaQuery.of(context).disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 200),
        child: KeyedSubtree(
          key: ValueKey('$role-$index'),
          child: index == -2 ? const VolunteerEventsScreen() : index == -1 ? roleHome : tabs[index],
        ),
      ),
      bottomNavigationBar: EPBottomNav(
        items: _items,
        // Role dashboards are reached from Profile; keep that tab selected
        // rather than leaving the shared dock without an active destination.
        currentIndex: index < 0 ? 3 : index,
        onTap: (i) {
          ref.read(bottomNavIndexProvider.notifier).state = i;
          if (i == 0) {
            ref.invalidate(approvedEventsProvider);
            ref.invalidate(myEventsProvider);
            ref.invalidate(myAssignmentsProvider);
            ref.invalidate(pendingReviewProvider);
          }
        },
      ),

    );
  }
}
