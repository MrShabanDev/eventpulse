import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_event.dart';
import '../models/category.dart';
import '../models/enums.dart';
import '../models/registration.dart';
import '../models/ticket.dart';
import '../models/app_notification.dart';
import '../models/volunteer_assignment.dart';
import '../models/seat_request.dart';
import '../models/event_report.dart';
import '../models/platform_setting.dart';
import '../models/audit_record.dart';
import '../repositories/admin_repository.dart';
import '../repositories/category_repository.dart';
import '../repositories/event_repository.dart';
import '../repositories/feedback_repository.dart';
import '../repositories/notification_repository.dart';
import '../repositories/registration_repository.dart';
import '../repositories/report_repository.dart';
import '../repositories/seat_request_repository.dart';
import '../repositories/ticket_repository.dart';
import '../repositories/volunteer_repository.dart';
import 'auth_provider.dart';

// ---------------------------------------------------------------------------
// Repository providers
// ---------------------------------------------------------------------------

final eventRepositoryProvider = Provider<EventRepository>(
  (ref) => EventRepository(),
);
final registrationRepositoryProvider = Provider<RegistrationRepository>(
  (ref) => RegistrationRepository(),
);
final ticketRepositoryProvider = Provider<TicketRepository>(
  (ref) => TicketRepository(),
);
final volunteerRepositoryProvider = Provider<VolunteerRepository>(
  (ref) => VolunteerRepository(),
);
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(),
);
final feedbackRepositoryProvider = Provider<FeedbackRepository>(
  (ref) => FeedbackRepository(),
);
final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(),
);
final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(),
);
final reportRepositoryProvider = Provider<ReportRepository>(
  (ref) => ReportRepository(),
);
final seatRequestRepositoryProvider = Provider<SeatRequestRepository>(
  (ref) => SeatRequestRepository(),
);

// ---------------------------------------------------------------------------
// UI state (search / filters / tabs)
// ---------------------------------------------------------------------------

final searchQueryProvider = StateProvider<String>((ref) => '');
final selectedCategoryProvider = StateProvider<String?>((ref) => null);
// -1 opens the role dashboard; -2 opens event-level volunteer assignments.
final bottomNavIndexProvider = StateProvider<int>((ref) => -1);

// ---------------------------------------------------------------------------
// Data providers
// ---------------------------------------------------------------------------

final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  return ref.watch(eventRepositoryProvider).listCategories();
});

final approvedEventsProvider = FutureProvider<List<AppEvent>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  final categoryId = ref.watch(selectedCategoryProvider);
  return ref
      .watch(eventRepositoryProvider)
      .listApproved(
        search: query.isEmpty ? null : query,
        categoryId: categoryId,
      );
});

final eventDetailProvider = FutureProvider.family<AppEvent, String>((
  ref,
  eventId,
) async {
  return ref.watch(eventRepositoryProvider).getById(eventId);
});

final myEventsProvider = FutureProvider<List<AppEvent>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.watch(eventRepositoryProvider).listMine(user.id);
});

final myRegistrationsProvider = FutureProvider.autoDispose<List<Registration>>((
  ref,
) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.watch(registrationRepositoryProvider).myRegistrations(user.id);
});

final myTicketsProvider = FutureProvider.autoDispose<List<Ticket>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.watch(registrationRepositoryProvider).myTickets(user.id);
});

/// A detail lookup is not limited by the first page of the ticket list. Its
/// account key prevents stale ticket details from crossing an account switch.
final myTicketDetailProvider = FutureProvider.autoDispose.family<
    Ticket?, ({String ticketId, String userId})>((ref, key) async {
  final user = ref.watch(currentUserProvider);
  if (user == null || user.id != key.userId) return null;
  return ref
      .watch(registrationRepositoryProvider)
      .myTicketById(key.ticketId, key.userId);
});

/// A registration state is keyed by both event and user so an account switch
/// cannot expose the previous account's cached ticket.
final registrationTicketProvider = FutureProvider.autoDispose.family<
    Ticket?, ({String eventId, String userId})>((ref, key) async {
  final user = ref.watch(currentUserProvider);
  if (user == null || user.id != key.userId) return null;
  return ref.watch(registrationRepositoryProvider).existingTicket(key.eventId, key.userId);
});

final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(const []);
  return ref.watch(notificationRepositoryProvider).watchMyNotifications(user.id);
});

// Uses the same live, bounded result as the notification list.
final unreadCountProvider = Provider.autoDispose<AsyncValue<int>>((ref) =>
    ref.watch(notificationsProvider).whenData((rows) => rows.where((n) => !n.isRead).length));

final myAssignmentsProvider =
    FutureProvider.autoDispose<List<VolunteerAssignment>>((ref) async {
      final user = ref.watch(currentUserProvider);
      if (user == null) return [];
      return ref.watch(volunteerRepositoryProvider).myAssignments(user.id);
    });

final pendingReviewProvider = FutureProvider.autoDispose<List<AppEvent>>((
  ref,
) async {
  return ref
      .watch(eventRepositoryProvider)
      .listByStatus(EventStatus.pendingReview);
});

final reviewEventsProvider = FutureProvider.autoDispose.family<List<AppEvent>, EventStatus>(
  (ref, status) => ref.watch(eventRepositoryProvider).listByStatus(status),
);

final pendingSeatRequestsProvider =
    FutureProvider.autoDispose<List<SeatRequest>>((ref) async {
      return ref.watch(adminRepositoryProvider).pendingSeatRequests();
    });

final openReportsProvider = FutureProvider.autoDispose<List<EventReport>>((
  ref,
) async {
  return ref.watch(reportRepositoryProvider).listOpen();
});

final closedReportsProvider = FutureProvider.autoDispose<List<EventReport>>((ref) async {
  return ref.watch(reportRepositoryProvider).listClosed();
});

final allCategoriesProvider = FutureProvider.autoDispose<List<Category>>((
  ref,
) async {
  return ref.watch(adminRepositoryProvider).allCategories();
});

final platformSettingsProvider =
    FutureProvider.autoDispose<List<PlatformSetting>>((ref) async {
      return ref.watch(adminRepositoryProvider).listSettings();
    });

final auditLogProvider = FutureProvider.autoDispose<List<AuditRecord>>((
  ref,
) async {
  return ref.watch(adminRepositoryProvider).auditLog();
});
