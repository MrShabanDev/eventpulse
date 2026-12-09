import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../models/enums.dart';
import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';

enum SignUpResult { signedIn, emailConfirmationRequired, failed }

/// Authentication state. The router watches this to guard routes.
class AuthState {
  const AuthState({
    this.profile,
    this.isLoading = false,
    this.error,
  });

  final UserProfile? profile;
  final bool isLoading;
  final String? error;

  bool get isAuthenticated => profile != null;
  UserRole? get role => profile?.role;

  AuthState copyWith({
    UserProfile? profile,
    bool? isLoading,
    String? error,
    bool clearProfile = false,
  }) {
    return AuthState(
      profile: clearProfile ? null : (profile ?? this.profile),
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repo) : super(const AuthState());

  final AuthRepository _repo;

  Future<void> restoreSession() async {
    if (!AppConfig.isSupabaseConfigured) return;
    state = state.copyWith(isLoading: true);
    try {
      final profile = await _repo.currentProfile();
      if (profile != null && profile.status != AccountStatus.active) {
        await _repo.signOut();
        state = state.copyWith(clearProfile: true, isLoading: false);
        return;
      }
      state = state.copyWith(profile: profile, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> signIn(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final profile = await _repo.signIn(email: email, password: password);
      if (profile.status != AccountStatus.active) {
        await _repo.signOut();
        state = state.copyWith(
          isLoading: false,
          error: 'This account is not active. Contact support.',
        );
        return false;
      }
      state = state.copyWith(profile: profile, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required UserRole role,
    String? university,
    String? department,
    String? organizationName,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final profile = await _repo.signUp(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        role: role,
        university: university,
        department: department,
        organizationName: organizationName,
      );
      if (profile == null) {
        state = state.copyWith(clearProfile: true, isLoading: false);
        return SignUpResult.emailConfirmationRequired;
      }
      state = state.copyWith(profile: profile, isLoading: false);
      return SignUpResult.signedIn;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return SignUpResult.failed;
    }
  }

  Future<void> signOut() async {
    final user = state.profile;
    if (user != null) {
      try {
        await _repo.clearFcmToken(user.id);
      } catch (_) {
        // A token cleanup failure must not trap the user in a session.
      }
    }
    await _repo.signOut();
    state = const AuthState();
  }

  Future<void> refreshProfile() async {
    final profile = state.profile;
    if (profile == null) return;
    final updated = await _repo.fetchProfile(profile.id);
    state = state.copyWith(profile: updated);
  }

  /// Clears client-side state when Supabase expires or revokes a session.
  void clearLocalSession() => state = const AuthState();

  void updateLocalProfile(UserProfile profile) {
    state = state.copyWith(profile: profile);
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(),
);

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref.watch(authRepositoryProvider)),
);

final currentUserProvider = Provider<UserProfile?>(
  (ref) => ref.watch(authProvider).profile,
);
