import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../models/enums.dart';
import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';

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
      state = state.copyWith(profile: profile, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> signIn(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final profile = await _repo.signIn(email: email, password: password);
      if (profile.isSuspended) {
        await _repo.signOut();
        state = state.copyWith(
          isLoading: false,
          error: 'This account is suspended. Contact support.',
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

  Future<bool> signUp({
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
      state = state.copyWith(profile: profile, isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AuthState();
  }

  Future<void> refreshProfile() async {
    final profile = state.profile;
    if (profile == null) return;
    final updated = await _repo.fetchProfile(profile.id);
    state = state.copyWith(profile: updated);
  }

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
