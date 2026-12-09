import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/ep/ep_bottom_nav.dart';
import '../admin/admin_dashboard_screen.dart';
import '../attendee/home_screen.dart';
import '../attendee/my_tickets_screen.dart';
import '../common/notifications_screen.dart';
import '../common/profile_screen.dart';
import '../organizer/organizer_events_screen.dart';
import '../volunteer/volunteer_events_screen.dart';

/// One four-tab dock for every role. The Home content adapts to the signed-in
/// role; the dock's labels, icons, dimensions and animation do not change.
class RoleShell extends ConsumerWidget {
  const RoleShell({super.key});

  static const _items = <EPBottomNavItem>[
    EPBottomNavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Home',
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
    final index = ref.watch(bottomNavIndexProvider).clamp(0, 3).toInt();
    final Widget roleHome = switch (role) {
      UserRole.attendee => const HomeScreen(),
      UserRole.organizer => const OrganizerEventsScreen(),
      UserRole.volunteer => const VolunteerEventsScreen(),
      UserRole.admin => const AdminDashboardScreen(),
    };
    final tabs = <Widget>[
      roleHome,
      const MyTicketsScreen(),
      const NotificationsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: MediaQuery.of(context).disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 200),
        child: KeyedSubtree(key: ValueKey('$role-$index'), child: tabs[index]),
      ),
      bottomNavigationBar: EPBottomNav(
        items: _items,
        currentIndex: index,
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
      floatingActionButton: role == UserRole.organizer && index == 0
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.createEvent),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New event'),
            )
          : null,
    );
  }
}
