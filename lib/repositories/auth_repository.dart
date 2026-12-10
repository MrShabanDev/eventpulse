import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/serialized_task_queue.dart';
import '../models/enums.dart';
import '../models/user_profile.dart';
import 'base_repository.dart';

/// Authentication + profile operations (FR-ACC-01..09, IF-SW-01).
class AuthRepository extends BaseRepository {
  // A sign-out cleanup must run after any already-started token save.
  final _pushTokenWrites = SerializedTaskQueue();

  /// Creates the auth user and the matching public profile row.
  /// A database trigger creates the profile even if confirmation is required.
  /// Returns null when the user must confirm email before signing in.
  Future<UserProfile?> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required UserRole role,
    String? university,
    String? department,
    String? organizationName,
  }) async {
    if (role != UserRole.attendee && role != UserRole.organizer) {
      throw const AuthException('This account type cannot be self-registered.');
    }
    final response = await client.auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: 'eventpulse://auth/confirm',
      data: {
        'full_name': fullName,
        'phone': phone,
        'role': role.value,
        'university': university,
        'department': department,
        'organization_name': organizationName,
      },
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Could not start registration. Please try again.');
    }
    if (response.session == null) return null;
    return fetchProfile(user.id);
  }

  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Sign-in failed. Please try again.');
    }
    return fetchProfile(user.id);
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  Future<void> sendPasswordReset(String email) async {
    await client.auth.resetPasswordForEmail(email, redirectTo: 'eventpulse://auth/reset-password');
  }

  Future<void> resendConfirmation(String email) async {
    await client.auth.resend(
      type: OtpType.signup,
      email: email,
      emailRedirectTo: 'eventpulse://auth/confirm',
    );
  }

  Future<UserProfile> fetchProfile(String userId) async {
    final row = await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .single();
    return UserProfile.fromJson(row);
  }

  Future<UserProfile?> currentProfile() async {
    final user = client.auth.currentUser;
    if (user == null) return null;
    return fetchProfile(user.id);
  }

  Future<void> updateProfile(UserProfile profile) async {
    await client
        .from('profiles')
        .update(profile.toUpdateJson())
        .eq('id', profile.id).select('id').single();
  }

  Future<void> saveFcmToken(String userId, String token) => _pushTokenWrites.run(() async {
    await client.rpc('bind_push_token', params: {'p_user_id': userId, 'p_token': token});
  });

  Future<void> clearFcmToken(String userId) => _pushTokenWrites.run(() async {
    await client.rpc('clear_push_token', params: {'p_user_id': userId});
  });

  Future<void> updateNotificationPreferences(String userId, {bool? pushEnabled, bool? emailEnabled}) async {
    final changes = <String, dynamic>{
      if (pushEnabled != null) 'push_enabled': pushEnabled,
      if (emailEnabled != null) 'email_enabled': emailEnabled,
    };
    if (changes.isEmpty) return;
    await client.from('profiles').update(changes).eq('id', userId).select('id').single();
  }

  /// Account deletion request (FR-ACC-07). The account is flagged and
  /// sign-in is blocked; final data handling follows the retention
  /// policy (OD-09) enforced by an admin/Edge Function.
  Future<void> requestAccountDeletion(String userId) async {
    if (client.auth.currentUser?.id != userId) {
      throw const AuthException('You can only request deletion of your own account.');
    }
    await client.rpc('request_account_deletion');
  }

  /// Admin: suspend / reactivate an account (FR-ACC-09, FR-ADM-03).
  Future<void> setAccountStatus(String userId, AccountStatus status) async {
    await client.rpc('set_account_status', params: {
      'p_user_id': userId,
      'p_status': status.value,
    });
  }

  /// Admin: user search (FR-ADM-03).
  Future<List<UserProfile>> searchUsers(String query) async {
    final rows = await client
        .from('profiles')
        .select()
        .or('full_name.ilike.%$query%,email.ilike.%$query%')
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(UserProfile.fromJson).toList();
  }

  Future<List<UserProfile>> listUsers({UserRole? role}) async {
    var query = client.from('profiles').select();
    if (role != null) query = query.eq('role', role.value);
    final rows = await query.order('created_at', ascending: false).limit(100);
    return rows.map(UserProfile.fromJson).toList();
  }
}
