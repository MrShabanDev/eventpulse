/// Domain enums. Stored in PostgreSQL as text with CHECK constraints
/// (see supabase/schema.sql).

enum UserRole { attendee, organizer, volunteer, admin }

extension UserRoleX on UserRole {
  String get value => name;

  String get label => switch (this) {
    UserRole.attendee => 'Attendee',
    UserRole.organizer => 'Organizer',
    UserRole.volunteer => 'Volunteer',
    UserRole.admin => 'Administrator',
  };

  static UserRole fromValue(String? value) {
    return UserRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => UserRole.attendee,
    );
  }
}

enum AccountStatus { active, suspended, deletionRequested, deleted }

extension AccountStatusX on AccountStatus {
  String get value =>
      this == AccountStatus.deletionRequested ? 'deletion_requested' : name;
  static AccountStatus fromValue(String? value) {
    return AccountStatus.values.firstWhere(
      (s) => s.value == value || s.name == value,
      // Unknown or missing account states must not be treated as active.
      orElse: () => throw const FormatException('Unrecognized account status'),
    );
  }
}

enum EventStatus { draft, pendingReview, approved, rejected, cancelled }

extension EventStatusX on EventStatus {
  String get value =>
      this == EventStatus.pendingReview ? 'pending_review' : name;

  String get label => switch (this) {
    EventStatus.draft => 'Draft',
    EventStatus.pendingReview => 'Pending Review',
    EventStatus.approved => 'Approved',
    EventStatus.rejected => 'Rejected',
    EventStatus.cancelled => 'Cancelled',
  };

  static EventStatus fromValue(String? value) {
    return EventStatus.values.firstWhere(
      (s) => s.value == value || s.name == value,
      orElse: () => EventStatus.draft,
    );
  }
}

enum RegistrationStatus { confirmed, cancelled }

extension RegistrationStatusX on RegistrationStatus {
  String get value => name;
  static RegistrationStatus fromValue(String? value) {
    return RegistrationStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => RegistrationStatus.confirmed,
    );
  }
}

enum TicketStatus { valid, used, invalidated }

extension TicketStatusX on TicketStatus {
  String get value => name;
  static TicketStatus fromValue(String? value) {
    return TicketStatus.values.firstWhere(
      (s) => s.name == value,
      // Do not turn an unknown or missing server status into a valid ticket.
      orElse: () => throw const FormatException('Unrecognized ticket status'),
    );
  }
}

enum SeatRequestStatus { pending, approved, rejected }

extension SeatRequestStatusX on SeatRequestStatus {
  String get value => name;
  static SeatRequestStatus fromValue(String? value) {
    return SeatRequestStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => SeatRequestStatus.pending,
    );
  }
}

enum NotificationType {
  registrationConfirmed,
  eventReminder,
  eventUpdated,
  eventCancelled,
  reviewDecision,
  seatRequestDecision,
  general,
}

extension NotificationTypeX on NotificationType {
  String get value => switch (this) {
    NotificationType.registrationConfirmed => 'registration_confirmed',
    NotificationType.eventReminder => 'event_reminder',
    NotificationType.eventUpdated => 'event_updated',
    NotificationType.eventCancelled => 'event_cancelled',
    NotificationType.reviewDecision => 'review_decision',
    NotificationType.seatRequestDecision => 'seat_request_decision',
    NotificationType.general => 'general',
  };
  static NotificationType fromValue(String? value) {
    return NotificationType.values.firstWhere(
      (s) => s.value == value || s.name == value,
      orElse: () => NotificationType.general,
    );
  }
}

enum ReportStatus { open, resolved, dismissed }

extension ReportStatusX on ReportStatus {
  String get value => name;
  static ReportStatus fromValue(String? value) {
    return ReportStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => ReportStatus.open,
    );
  }
}

/// Result of an online ticket verification (FR-TKT-06..11).
enum VerificationOutcome {
  success,
  alreadyUsed,
  invalid,
  cancelledEvent,
  wrongEvent,
  notAssigned,
  offline,
  unknown,
}

extension VerificationOutcomeX on VerificationOutcome {
  String get message => switch (this) {
    VerificationOutcome.success => 'Ticket verified. Check-in recorded.',
    VerificationOutcome.alreadyUsed =>
      'This ticket has already been checked in.',
    VerificationOutcome.invalid => 'This ticket could not be verified.',
    VerificationOutcome.cancelledEvent =>
      'This event has been cancelled. The ticket is no longer valid.',
    VerificationOutcome.wrongEvent =>
      'This ticket belongs to a different event.',
    VerificationOutcome.notAssigned => 'You are not assigned to this event.',
    VerificationOutcome.offline =>
      'No internet connection. The operation has not been completed.',
    VerificationOutcome.unknown =>
      'The check-in could not be confirmed. Check the attendance record before trying again.',
  };
}
