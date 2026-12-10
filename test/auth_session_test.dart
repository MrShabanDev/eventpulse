import 'dart:async';

import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _user = UserProfile(id: 'u1', email: 'u1@example.test', fullName: 'First',
    phone: '', role: UserRole.attendee, status: AccountStatus.active);
const _other = UserProfile(id: 'u2', email: 'u2@example.test', fullName: 'Second',
    phone: '', role: UserRole.attendee, status: AccountStatus.active);

class _AuthRepository extends AuthRepository {
  final restores = <Completer<UserProfile?>>[];
  final login = Completer<UserProfile>();
  final refresh = Completer<UserProfile>();
  final clearToken = Completer<void>();
  int signOutCalls = 0;
  void Function()? onSignOut;

  @override
  Future<UserProfile?> currentProfile() {
    final result = Completer<UserProfile?>();
    restores.add(result);
    return result.future;
  }

  @override
  Future<UserProfile> signIn({required String email, required String password}) => login.future;

  @override
  Future<UserProfile> fetchProfile(String userId) => refresh.future;

  @override
  Future<void> clearFcmToken(String userId) => clearToken.future;

  @override
  Future<void> signOut() async {
    signOutCalls++;
    onSignOut?.call();
  }
}

ProviderContainer _container(_AuthRepository repo) => ProviderContainer(overrides: [
  authProvider.overrideWith((ref) => AuthNotifier(repo, configured: true)),
]);

void main() {
  test('a signed-out event invalidates an unfinished restore', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    final pending = auth.restoreSession();
    expect(container.read(authProvider).isLoading, isTrue);
    auth.clearLocalSession();
    repo.restores.single.complete(_user);
    await pending;
    expect(container.read(authProvider).profile, isNull);
    expect(container.read(authProvider).isLoading, isFalse);
  });

  test('a restore with no session clears an existing local profile', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    auth.updateLocalProfile(_user);
    final pending = auth.restoreSession();
    repo.restores.single.complete(null);
    await pending;
    expect(container.read(authProvider).profile, isNull);
    expect(container.read(authProvider).isLoading, isFalse);
  });

  test('the latest restore wins when requests finish out of order', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    final older = auth.restoreSession();
    final newer = auth.restoreSession();
    repo.restores[1].complete(_user);
    await newer;
    repo.restores[0].complete(null);
    await older;
    expect(container.read(authProvider).profile?.id, 'u1');
    expect(container.read(authProvider).isLoading, isFalse);
  });

  test('a stale restore cannot overwrite a newer local profile edit', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    auth.updateLocalProfile(_user);
    final pending = auth.restoreSession();
    auth.updateLocalProfile(_user.copyWith(fullName: 'Updated'));
    repo.restores.single.complete(_user);
    await pending;
    expect(container.read(authProvider).profile?.fullName, 'Updated');
    expect(container.read(authProvider).isLoading, isFalse);
  });

  test('a signed-out event invalidates an unfinished sign-in', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    final pending = auth.signIn('u1@example.test', 'password1');
    auth.clearLocalSession();
    repo.login.complete(_user);
    expect(await pending, isFalse);
    expect(container.read(authProvider).profile, isNull);
  });

  test('a profile refresh cannot replace a different session', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    auth.updateLocalProfile(_user);
    final pending = auth.refreshProfile();
    auth.updateLocalProfile(_other);
    repo.refresh.complete(_user.copyWith(fullName: 'Stale'));
    await pending;
    expect(container.read(authProvider).profile?.id, 'u2');
  });

  test('a suspended account stays signed out and retains the useful error', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    repo.onSignOut = auth.clearLocalSession;
    final pending = auth.signIn('u1@example.test', 'password1');
    repo.login.complete(_user.copyWith(status: AccountStatus.suspended));
    expect(await pending, isFalse);
    expect(repo.signOutCalls, 1);
    expect(container.read(authProvider).profile, isNull);
    expect(container.read(authProvider).error, contains('not active'));
  });

  test('a new session is not signed out by old token cleanup', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    auth.updateLocalProfile(_user);
    final pending = auth.signOut();
    auth.updateLocalProfile(_other);
    repo.clearToken.complete();
    await pending;
    expect(repo.signOutCalls, 0);
    expect(container.read(authProvider).profile?.id, 'u2');
  });

  test('disposing the notifier during restoration is safe', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    final pending = container.read(authProvider.notifier).restoreSession();
    container.dispose();
    repo.restores.single.complete(_user);
    await pending;
  });
}
