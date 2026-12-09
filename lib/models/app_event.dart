import 'enums.dart';

/// Row of `events`.
class AppEvent {
  const AppEvent({
    required this.id,
    required this.organizerId,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.venue,
    required this.capacity,
    required this.status,
    this.posterUrl,
    this.contactEmail,
    this.contactPhone,
    this.registrationCount = 0,
    this.checkedInCount = 0,
    this.categoryName,
    this.organizerName,
    this.rejectionReason,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String organizerId;
  final String title;
  final String description;
  final String categoryId;
  final DateTime date;
  final DateTime startTime;
  final DateTime endTime;
  final String venue;
  final int capacity;
  final EventStatus status;
  final String? posterUrl;
  final String? contactEmail;
  final String? contactPhone;

  /// Denormalized counts (maintained by RPCs) for fast listing.
  final int registrationCount;
  final int checkedInCount;

  /// Joined display fields (not stored columns).
  final String? categoryName;
  final String? organizerName;
  final String? rejectionReason;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  int get seatsLeft => capacity - registrationCount;
  bool get isFull => seatsLeft <= 0;
  bool get isApproved => status == EventStatus.approved;
  bool get isUpcoming => startTime.isAfter(DateTime.now());

  factory AppEvent.fromJson(Map<String, dynamic> json) {
    String? joinedName(dynamic value) {
      if (value is Map) {
        return (value['name'] ?? value['full_name']) as String?;
      }
      if (value is List && value.isNotEmpty && value.first is Map) {
        final first = value.first as Map;
        return (first['name'] ?? first['full_name']) as String?;
      }
      return null;
    }

    return AppEvent(
      id: json['id'] as String,
      organizerId: json['organizer_id'] as String,
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      categoryId: (json['category_id'] as String?) ?? '',
      date: DateTime.tryParse(json['event_date'] as String? ?? '') ??
          DateTime.now(),
      startTime:
          DateTime.tryParse(json['start_time'] as String? ?? '') ??
              DateTime.now(),
      endTime: DateTime.tryParse(json['end_time'] as String? ?? '') ??
          DateTime.now(),
      venue: (json['venue'] as String?) ?? '',
      capacity: (json['capacity'] as num?)?.toInt() ?? 0,
      status: EventStatusX.fromValue(json['status'] as String?),
      posterUrl: json['poster_url'] as String?,
      contactEmail: json['contact_email'] as String?,
      contactPhone: json['contact_phone'] as String?,
      registrationCount:
          (json['registration_count'] as num?)?.toInt() ?? 0,
      checkedInCount: (json['checked_in_count'] as num?)?.toInt() ?? 0,
      categoryName: joinedName(json['categories']),
      organizerName: joinedName(json['profiles']),
      rejectionReason: json['rejection_reason'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.tryParse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'organizer_id': organizerId,
        'title': title,
        'description': description,
        'category_id': categoryId,
        'event_date': date.toIso8601String().substring(0, 10),
        // PostgreSQL timestamptz must receive an explicit offset; a local
        // ISO string without one would be interpreted in the server zone.
        'start_time': startTime.toUtc().toIso8601String(),
        'end_time': endTime.toUtc().toIso8601String(),
        'venue': venue,
        'capacity': capacity,
        'status': status.value,
        'poster_url': posterUrl,
        'contact_email': contactEmail,
        'contact_phone': contactPhone,
      };

  AppEvent copyWith({
    String? title,
    String? description,
    String? categoryId,
    DateTime? date,
    DateTime? startTime,
    DateTime? endTime,
    String? venue,
    int? capacity,
    EventStatus? status,
    String? posterUrl,
    String? contactEmail,
    String? contactPhone,
    bool clearContactEmail = false,
    bool clearContactPhone = false,
  }) {
    return AppEvent(
      id: id,
      organizerId: organizerId,
      title: title ?? this.title,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      venue: venue ?? this.venue,
      capacity: capacity ?? this.capacity,
      status: status ?? this.status,
      posterUrl: posterUrl ?? this.posterUrl,
      contactEmail: clearContactEmail ? null : (contactEmail ?? this.contactEmail),
      contactPhone: clearContactPhone ? null : (contactPhone ?? this.contactPhone),
      registrationCount: registrationCount,
      checkedInCount: checkedInCount,
      categoryName: categoryName,
      organizerName: organizerName,
      rejectionReason: rejectionReason,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
