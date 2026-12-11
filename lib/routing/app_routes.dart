/// Route paths (single source of truth for navigation).
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String setupRequired = '/setup-required';
  static const String onboarding = '/onboarding';
  static const String welcome = '/welcome';
  static const String authConfirm = '/confirm';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';

  static const String home = '/home';
  static const String search = '/search';
  static const String eventDetails = '/event/:id';
  static const String registerEvent = '/register-event/:id';
  static const String registrationSuccess = '/registration-success/:id';
  static const String ticketDetail = '/ticket/:id';
  static const String feedback = '/feedback/:id';
  static const String reportEvent = '/report-event/:id';

  static const String createEvent = '/create-event';
  static const String editEvent = '/edit-event/:id';
  static const String eventManage = '/event-manage/:id';
  static const String eventRegistrations = '/event-registrations/:id';
  static const String attendanceReport = '/attendance-report/:id';
  static const String volunteers = '/volunteers/:id';
  static const String seatRequest = '/seat-request/:id';
  static const String organizerFeedback = '/organizer-feedback/:id';

  static const String scanner = '/scanner/:eventId';

  static const String eventReview = '/admin/review';
  static const String eventReviewDetail = '/admin/review/:id';
  static const String adminUsers = '/admin/users';
  static const String adminCategories = '/admin/categories';
  static const String adminSeatRequests = '/admin/seat-requests';
  static const String adminReports = '/admin/reports';
  static const String adminSettings = '/admin/settings';
  static const String auditLog = '/admin/audit-log';

  static const String notifications = '/notifications';
  static const String profile = '/profile';
  static const String editProfile = '/edit-profile';
  static const String settings = '/settings';
  static const String help = '/help';
  static const String accountDeletion = '/account-deletion';

  // Path builders
  static String eventDetailsPath(String id) => '/event/$id';
  static String registerEventPath(String id) => '/register-event/$id';
  static String registrationSuccessPath(String id) =>
      '/registration-success/$id';
  static String ticketDetailPath(String id) => '/ticket/$id';
  static String feedbackPath(String id) => '/feedback/$id';
  static String reportEventPath(String id) => '/report-event/$id';
  static String editEventPath(String id) => '/edit-event/$id';
  static String eventManagePath(String id) => '/event-manage/$id';
  static String eventRegistrationsPath(String id) =>
      '/event-registrations/$id';
  static String attendanceReportPath(String id) => '/attendance-report/$id';
  static String volunteersPath(String id) => '/volunteers/$id';
  static String seatRequestPath(String id) => '/seat-request/$id';
  static String organizerFeedbackPath(String id) =>
      '/organizer-feedback/$id';
  static String scannerPath(String eventId) => '/scanner/$eventId';
  static String eventReviewDetailPath(String id) => '/admin/review/$id';
}
