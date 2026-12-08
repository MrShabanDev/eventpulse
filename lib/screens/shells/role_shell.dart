import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/custom_bottom_navigation_bar.dart';
import '../admin/admin_dashboard_screen.dart';
import '../attendee/home_screen.dart';
import '../attendee/my_tickets_screen.dart';
import '../common/notifications_screen.dart';
import '../common/profile_screen.dart';
import '../organizer/organizer_events_screen.dart';
import '../volunteer/volunteer_events_screen.dart';

/// Role-based shell. Each role gets its own tabs but ALL tabs use the
/// single [CustomBottomNavigationBar] widget (Section 4).
class RoleShell extends ConsumerWidget {
  const RoleShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).role ?? UserRole.attendee;
    final index = ref.watch(bottomNavIndexProvider);

    final (tabs, items) = switch (role) {
      UserRole.attendee => (
          <Widget>[
            const HomeScreen(),
            const MyTicketsScreen(),
            const NotificationsScreen(),
            const ProfileScreen(),
          ],
          <CustomBottomNavItem>[
            const CustomBottomNavItem(
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded,
              label: 'Home',
            ),
            const CustomBottomNavItem(
              icon: Icons.confirmation_number_outlined,
              selectedIcon: Icons.confirmation_number_rounded,
              label: 'Tickets',
            ),
            const CustomBottomNavItem(
              icon: Icons.notifications_outlined,
              selectedIcon: Icons.notifications_rounded,
              label: 'Alerts',
            ),
            const CustomBottomNavItem(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: 'Profile',
            ),
          ],
        ),
      UserRole.organizer => (
          <Widget>[
            const OrganizerEventsScreen(),
            const NotificationsScreen(),
            const ProfileScreen(),
          ],
          <CustomBottomNavItem>[
            const CustomBottomNavItem(
              icon: Icons.event_outlined,
              selectedIcon: Icons.event_rounded,
              label: 'My Events',
            ),
            const CustomBottomNavItem(
              icon: Icons.notifications_outlined,
              selectedIcon: Icons.notifications_rounded,
              label: 'Alerts',
            ),
            const CustomBottomNavItem(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: 'Profile',
            ),
          ],
        ),
      UserRole.volunteer => (
          <Widget>[
            const VolunteerEventsScreen(),
            const NotificationsScreen(),
            const ProfileScreen(),
          ],
          <CustomBottomNavItem>[
            const CustomBottomNavItem(
              icon: Icons.assignment_outlined,
              selectedIcon: Icons.assignment_rounded,
              label: 'Assigned',
            ),
            const CustomBottomNavItem(
              icon: Icons.notifications_outlined,
              selectedIcon: Icons.notifications_rounded,
              label: 'Alerts',
            ),
            const CustomBottomNavItem(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: 'Profile',
            ),
          ],
        ),
      UserRole.admin => (
          <Widget>[
            const AdminDashboardScreen(),
            const NotificationsScreen(),
            const ProfileScreen(),
          ],
          <CustomBottomNavItem>[
            const CustomBottomNavItem(
              icon: Icons.admin_panel_settings_outlined,
              selectedIcon: Icons.admin_panel_settings_rounded,
              label: 'Admin',
            ),
            const CustomBottomNavItem(
              icon: Icons.notifications_outlined,
              selectedIcon: Icons.notifications_rounded,
              label: 'Alerts',
            ),
            const CustomBottomNavItem(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: 'Profile',
            ),
          ],
        ),
    };

    final safeIndex = index >= tabs.length ? 0 : index;

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: KeyedSubtree(
          key: ValueKey('$role-$safeIndex'),
          child: tabs[safeIndex],
        ),
      ),
      bottomNavigationBar: CustomBottomNavigationBar(
        items: items,
        currentIndex: safeIndex,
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
      floatingActionButton: (role == UserRole.organizer && safeIndex == 0)
          ? FloatingActionButton.extended(
              onPressed: () => context.push(AppRoutes.createEvent),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New Event'),
            )
          : null,
    );
  }
}
