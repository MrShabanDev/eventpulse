import 'enums.dart';

/// Row of `profiles` (public.users equivalent in Supabase).
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.status,
    this.university,
    this.department,
    this.organizationName,
    this.avatarUrl,
    this.fcmToken,
    this.pushEnabled = true,
    this.emailEnabled = true,
    this.createdAt,
  });

  final String id;
  final String email;
  final String fullName;
  final String phone;
  final UserRole role;
  final AccountStatus status;
  final String? university;
  final String? department;
  final String? organizationName;
  final String? avatarUrl;
  final String? fcmToken;
  final bool pushEnabled;
  final bool emailEnabled;
  final DateTime? createdAt;

  bool get isSuspended => status == AccountStatus.suspended;
  bool get isAdmin => role == UserRole.admin;
  bool get isOrganizer => role == UserRole.organizer;
  bool get isAttendee => role == UserRole.attendee;
  bool get isVolunteer => role == UserRole.volunteer;

  String get initials {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: (json['email'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      role: UserRoleX.fromValue(json['role'] as String?),
      status: AccountStatusX.fromValue(json['account_status'] as String?),
      university: json['university'] as String?,
      department: json['department'] as String?,
      organizationName: json['organization_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      fcmToken: json['fcm_token'] as String?,
      pushEnabled: (json['push_enabled'] as bool?) ?? true,
      emailEnabled: (json['email_enabled'] as bool?) ?? true,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'full_name': fullName,
      'phone': phone,
      'university': university,
      'department': department,
      'organization_name': organizationName,
      'avatar_url': avatarUrl,
    };
  }

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? university,
    String? department,
    String? organizationName,
    String? avatarUrl,
    String? fcmToken,
    bool? pushEnabled,
    bool? emailEnabled,
    AccountStatus? status,
    bool clearUniversity = false,
    bool clearDepartment = false,
    bool clearOrganizationName = false,
  }) {
    return UserProfile(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      role: role,
      status: status ?? this.status,
      university: clearUniversity ? null : (university ?? this.university),
      department: clearDepartment ? null : (department ?? this.department),
      organizationName: clearOrganizationName ? null : (organizationName ?? this.organizationName),
      avatarUrl: avatarUrl ?? this.avatarUrl,
      fcmToken: fcmToken ?? this.fcmToken,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      emailEnabled: emailEnabled ?? this.emailEnabled,
      createdAt: createdAt,
    );
  }
}
