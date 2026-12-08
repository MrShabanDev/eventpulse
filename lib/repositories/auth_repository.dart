import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/enums.dart';
import '../models/user_profile.dart';
import 'base_repository.dart';

/// Authentication + profile operations (FR-ACC-01..09, IF-SW-01).
class AuthRepository extends BaseRepository {
  /// Creates the auth user and the matching public profile row.
  /// The profile insert is protected by RLS (users may insert their own).
  Future<UserProfile> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required UserRole role,
    String? university,
    String? department,
    String? organizationName,
  }) async {
    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role.value,
      },
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException(
        'Account created. Please confirm your email, then sign in.',
      );
    }

    final profile = await client.from('profiles').insert({
      'id': user.id,
      'email': email,
      'full_name': fullName,
      'phone': phone,
      'role': role.value,
      'university': university,
      'department': department,
      'organization_name': organizationName,
    }).select().single();

    return UserProfile.fromJson(profile);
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
    await client.auth.resetPasswordForEmail(email);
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
        .eq('id', profile.id);
  }

  Future<void> saveFcmToken(String userId, String token) async {
    await client
        .from('profiles')
        .update({'fcm_token': token}).eq('id', userId);
  }

  /// Account deletion request (FR-ACC-07). The account is flagged and
  /// sign-in is blocked; final data handling follows the retention
  /// policy (OD-09) enforced by an admin/Edge Function.
  Future<void> requestAccountDeletion(String userId) async {
    await client.from('profiles').update({
      'account_status': AccountStatus.deletionRequested.value,
    }).eq('id', userId);
  }

  /// Admin: suspend / reactivate an account (FR-ACC-09, FR-ADM-03).
  Future<void> setAccountStatus(String userId, AccountStatus status) async {
    await client.from('profiles').update({
      'account_status': status.value,
    }).eq('id', userId);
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
