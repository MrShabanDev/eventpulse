import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../models/enums.dart';
import '../screens/admin/admin_categories_screen.dart';
import '../screens/admin/admin_reports_screen.dart';
import '../screens/admin/admin_seat_requests_screen.dart';
import '../screens/admin/admin_settings_screen.dart';
import '../screens/admin/admin_users_screen.dart';
import '../screens/admin/audit_log_screen.dart';
import '../screens/admin/event_review_detail_screen.dart';
import '../screens/admin/event_review_screen.dart';
import '../screens/attendee/event_details_screen.dart';
import '../screens/attendee/feedback_screen.dart';
import '../screens/attendee/registration_screen.dart';
import '../screens/attendee/registration_success_screen.dart';
import '../screens/attendee/report_event_screen.dart';
import '../screens/attendee/search_screen.dart';
import '../screens/attendee/ticket_detail_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/confirm_email_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/onboarding_screen.dart';
import '../screens/auth/welcome_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/reset_password_screen.dart';
import '../screens/common/account_deletion_screen.dart';
import '../screens/common/edit_profile_screen.dart';
import '../screens/common/help_screen.dart';
import '../screens/common/notifications_screen.dart';
import '../screens/common/profile_screen.dart';
import '../screens/common/settings_screen.dart';
import '../screens/organizer/attendance_report_screen.dart';
import '../screens/organizer/create_event_screen.dart';
import '../screens/organizer/event_manage_screen.dart';
import '../screens/organizer/event_registrations_screen.dart';
import '../screens/organizer/organizer_feedback_screen.dart';
import '../screens/organizer/seat_request_screen.dart';
import '../screens/organizer/volunteers_screen.dart';
import '../screens/setup_required_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/volunteer/scanner_screen.dart';
import '../screens/shells/role_shell.dart';
import 'app_routes.dart';

/// Application router with authentication + role guards (IF-UI-03/06).
///
/// Guards are enforced here AND in Supabase RLS/RPCs — hiding UI alone
/// is never treated as access control (Section 2.6).
class AppRouter {
  AppRouter._();

  static CustomTransitionPage<void> _targetPage(
    BuildContext context,
    GoRouterState state,
    Widget child,
  ) {
    final reduced = MediaQuery.of(context).disableAnimations;
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: reduced ? Duration.zero : const Duration(milliseconds: 380),
      reverseTransitionDuration: reduced ? Duration.zero : const Duration(milliseconds: 260),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          key: const ValueKey('target-route-fade'),
          opacity: eased,
          child: SlideTransition(
            key: const ValueKey('target-route-slide'),
            position: Tween<Offset>(
              begin: const Offset(0, 0.035),
              end: Offset.zero,
            ).animate(eased),
            child: child,
          ),
        );
      },
    );
  }

  static GoRouter create({
    required bool Function() isAuthenticated,
    required UserRole? Function() currentRole,
  }) {
    return GoRouter(
      initialLocation: AppRoutes.splash,
      redirect: (context, state) {
        final location = state.matchedLocation;
        final publicRoutes = {
          AppRoutes.splash,
          AppRoutes.setupRequired,
          AppRoutes.onboarding,
          AppRoutes.welcome,
          AppRoutes.authConfirm,
          AppRoutes.login,
          AppRoutes.register,
          AppRoutes.forgotPassword,
          AppRoutes.resetPassword,
        };

        if (!AppConfig.isSupabaseConfigured) {
          return location == AppRoutes.setupRequired
              ? null
              : AppRoutes.setupRequired;
        }

        final authed = isAuthenticated();
        final isPublic = publicRoutes.contains(location);

        if (!authed && !isPublic) return AppRoutes.login;
        if (authed && (location == AppRoutes.onboarding ||
            location == AppRoutes.welcome ||
            location == AppRoutes.authConfirm ||
            location == AppRoutes.login ||
            location == AppRoutes.register ||
            location == AppRoutes.splash)) {
          return AppRoutes.home;
        }

        // Role guards
        final role = currentRole();
        if (authed && role != null) {
          if (location.startsWith('/admin') && role != UserRole.admin) {
            return AppRoutes.home;
          }
          if (location == AppRoutes.createEvent ||
              location.startsWith('/edit-event') ||
              location.startsWith('/event-manage') ||
              location.startsWith('/event-registrations') ||
              location.startsWith('/attendance-report') ||
              location.startsWith('/volunteers') ||
              location.startsWith('/seat-request') ||
              location.startsWith('/organizer-feedback')) {
            if (role != UserRole.organizer && role != UserRole.admin) {
              return AppRoutes.home;
            }
          }
          // Any signed-in user may have an event-level volunteer assignment.
          // The verification RPC, not the global role, authorizes each scan.

        }
        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.splash,
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRoutes.setupRequired,
          builder: (context, state) => const SetupRequiredScreen(),
        ),
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (context, state) => const OnboardingScreen(),
        ),
        GoRoute(
          path: AppRoutes.welcome,
          builder: (context, state) => const WelcomeScreen(),
        ),
        GoRoute(
          path: AppRoutes.authConfirm,
          builder: (context, state) => const ConfirmEmailScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: AppRoutes.register,
          builder: (context, state) => RegisterScreen(
            initialRole: state.uri.queryParameters['role'] == 'organizer'
                ? UserRole.organizer : UserRole.attendee,
          ),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (context, state) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: AppRoutes.resetPassword,
          builder: (context, state) => const ResetPasswordScreen(),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => const RoleShell(),
        ),
        GoRoute(
          path: AppRoutes.search,
          pageBuilder: (context, state) =>
              _targetPage(context, state, const SearchScreen()),
        ),
        GoRoute(
          path: AppRoutes.eventDetails,
          builder: (context, state) => EventDetailsScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.registerEvent,
          pageBuilder: (context, state) => _targetPage(
            context,
            state,
            RegistrationScreen(eventId: state.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: AppRoutes.registrationSuccess,
          builder: (context, state) => RegistrationSuccessScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.ticketDetail,
          builder: (context, state) => TicketDetailScreen(
            ticketId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.feedback,
          builder: (context, state) => FeedbackScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.reportEvent,
          builder: (context, state) => ReportEventScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.createEvent,
          builder: (context, state) => const CreateEventScreen(),
        ),
        GoRoute(
          path: AppRoutes.editEvent,
          builder: (context, state) => CreateEventScreen(
            eventId: state.pathParameters['id'],
          ),
        ),
        GoRoute(
          path: AppRoutes.eventManage,
          builder: (context, state) => EventManageScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.eventRegistrations,
          builder: (context, state) => EventRegistrationsScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.attendanceReport,
          builder: (context, state) => AttendanceReportScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.volunteers,
          builder: (context, state) => VolunteersScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.seatRequest,
          builder: (context, state) => SeatRequestScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.organizerFeedback,
          builder: (context, state) => OrganizerFeedbackScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.scanner,
          builder: (context, state) => ScannerScreen(
            eventId: state.pathParameters['eventId']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.eventReview,
          builder: (context, state) => const EventReviewScreen(),
        ),
        GoRoute(
          path: AppRoutes.eventReviewDetail,
          builder: (context, state) => EventReviewDetailScreen(
            eventId: state.pathParameters['id']!,
          ),
        ),
        GoRoute(
          path: AppRoutes.adminUsers,
          builder: (context, state) => const AdminUsersScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminCategories,
          builder: (context, state) => const AdminCategoriesScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminSeatRequests,
          builder: (context, state) => const AdminSeatRequestsScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminReports,
          builder: (context, state) => const AdminReportsScreen(),
        ),
        GoRoute(
          path: AppRoutes.adminSettings,
          builder: (context, state) => const AdminSettingsScreen(),
        ),
        GoRoute(
          path: AppRoutes.auditLog,
          builder: (context, state) => const AuditLogScreen(),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (context, state) => const NotificationsScreen(),
        ),
        GoRoute(
          path: AppRoutes.profile,
          builder: (context, state) => const ProfileScreen(),
        ),
        GoRoute(
          path: AppRoutes.editProfile,
          builder: (context, state) => const EditProfileScreen(),
        ),
        GoRoute(
          path: AppRoutes.settings,
          builder: (context, state) => const SettingsScreen(),
        ),
        GoRoute(
          path: AppRoutes.help,
          builder: (context, state) => const HelpScreen(),
        ),
        GoRoute(
          path: AppRoutes.accountDeletion,
          builder: (context, state) => const AccountDeletionScreen(),
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(child: Text('Page not found: ${state.uri}')),
      ),
    );
  }
}
