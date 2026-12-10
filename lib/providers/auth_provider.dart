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
    this.isSigningOut = false,
    this.error,
  });

  final UserProfile? profile;
  final bool isLoading;
  final bool isSigningOut;
  final String? error;

  bool get isAuthenticated => profile != null;
  UserRole? get role => profile?.role;

  AuthState copyWith({
    UserProfile? profile,
    bool? isLoading,
    bool? isSigningOut,
    String? error,
    bool clearProfile = false,
  }) {
    return AuthState(
      profile: clearProfile ? null : (profile ?? this.profile),
      isLoading: isLoading ?? this.isLoading,
      isSigningOut: isSigningOut ?? this.isSigningOut,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repo, {bool? configured})
      : _configured = configured ?? AppConfig.isSupabaseConfigured,
        super(const AuthState());

  final AuthRepository _repo;
  final bool _configured;
  int _sessionGeneration = 0;
  int _restoreGeneration = 0;

  bool _current(int generation) => mounted && generation == _sessionGeneration;

  Future<void> _rejectInactiveAccount() async {
    state = const AuthState(error: 'This account is not active. Contact support.');
    try {
      await _repo.signOut();
    } catch (_) {
      // The profile remains blocked locally; server-side RLS also checks status.
    }
  }

  Future<void> restoreSession() async {
    if (!_configured) return;
    final generation = _sessionGeneration;
    final restore = ++_restoreGeneration;
    final initialProfile = state.profile;
    state = state.copyWith(isLoading: true);
    try {
      final profile = await _repo.currentProfile();
      if (!_current(generation) || restore != _restoreGeneration) return;
      // A sign-in or profile edit may have completed while restoration waited.
      if (state.profile != initialProfile) {
        state = state.copyWith(isLoading: false);
        return;
      }
      if (profile != null && profile.status != AccountStatus.active) {
        await _rejectInactiveAccount();
        return;
      }
      state = state.copyWith(
        profile: profile,
        clearProfile: profile == null,
        isLoading: false,
      );
    } catch (_) {
      if (_current(generation) && restore == _restoreGeneration) {
        state = state.copyWith(isLoading: false);
      }
    }
  }

  Future<bool> signIn(String email, String password) async {
    final generation = ++_sessionGeneration;
    state = state.copyWith(isLoading: true, isSigningOut: false, error: null);
    try {
      final profile = await _repo.signIn(email: email, password: password);
      if (!_current(generation)) return false;
      if (profile.status != AccountStatus.active) {
        await _rejectInactiveAccount();
        return false;
      }
      state = state.copyWith(profile: profile, isLoading: false);
      return true;
    } catch (e) {
      if (_current(generation)) {
        state = state.copyWith(isLoading: false, error: e.toString());
      }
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
    final generation = ++_sessionGeneration;
    state = state.copyWith(isLoading: true, isSigningOut: false, error: null);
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
      if (!_current(generation)) return SignUpResult.failed;
      if (profile == null) {
        state = state.copyWith(clearProfile: true, isLoading: false);
        return SignUpResult.emailConfirmationRequired;
      }
      if (profile.status != AccountStatus.active) {
        await _rejectInactiveAccount();
        return SignUpResult.failed;
      }
      state = state.copyWith(profile: profile, isLoading: false);
      return SignUpResult.signedIn;
    } catch (e) {
      if (_current(generation)) {
        state = state.copyWith(isLoading: false, error: e.toString());
      }
      return SignUpResult.failed;
    }
  }

  Future<void> signOut() async {
    if (state.isSigningOut) return;
    final generation = ++_sessionGeneration;
    final user = state.profile;
    // Stop accepting new token saves before queued cleanup starts. An already
    // running save is serialized ahead of clearFcmToken by the repository.
    state = state.copyWith(isSigningOut: true);
    try {
      if (user != null) {
        try {
          await _repo.clearFcmToken(user.id).timeout(const Duration(seconds: 5));
        } catch (_) {
          // Failed cleanup must not trap the user in a session. Push content
          // is generic because offline revocation cannot be guaranteed.
        }
      }
      if (!_current(generation)) return;
      await _repo.signOut();
      if (_current(generation)) state = const AuthState();
    } catch (_) {
      if (_current(generation)) state = state.copyWith(isSigningOut: false);
      rethrow;
    }
  }

  Future<void> refreshProfile() async {
    final profile = state.profile;
    if (profile == null) return;
    final generation = _sessionGeneration;
    final updated = await _repo.fetchProfile(profile.id);
    if (!_current(generation) || state.profile != profile) return;
    state = state.copyWith(profile: updated);
  }

  /// Invalidates in-flight work when Supabase expires or revokes a session,
  /// even if no profile had finished loading yet.
  void clearLocalSession() {
    _sessionGeneration++;
    state = AuthState(error: state.profile == null ? state.error : null);
  }

  void updateLocalProfile(UserProfile profile) {
    final switched = state.profile?.id != profile.id;
    if (switched) _sessionGeneration++;
    state = state.copyWith(profile: profile, isSigningOut: switched ? false : null);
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
