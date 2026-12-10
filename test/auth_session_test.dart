import 'dart:async';

import 'package:eventpulse/core/theme/app_theme.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/models/user_profile.dart';
import 'package:eventpulse/providers/auth_provider.dart';
import 'package:eventpulse/repositories/auth_repository.dart';
import 'package:eventpulse/screens/auth/login_screen.dart';
import 'package:flutter/material.dart';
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
  int signInCalls = 0;
  Object? signOutError;
  void Function()? onSignOut;

  @override
  Future<UserProfile?> currentProfile() {
    final result = Completer<UserProfile?>();
    restores.add(result);
    return result.future;
  }

  @override
  Future<UserProfile> signIn({required String email, required String password}) {
    signInCalls++;
    return login.future;
  }

  @override
  Future<UserProfile> fetchProfile(String userId) => refresh.future;

  @override
  Future<void> clearFcmToken(String userId) => clearToken.future;

  @override
  Future<void> signOut() async {
    signOutCalls++;
    onSignOut?.call();
    if (signOutError != null) throw signOutError!;
  }
}

ProviderContainer _container(_AuthRepository repo) => ProviderContainer(overrides: [
  authProvider.overrideWith((ref) => AuthNotifier(repo, configured: true)),
]);

void main() {
  testWidgets('password submit callback cannot start two sign-ins while pending', (tester) async {
    final repo = _AuthRepository();
    await tester.pumpWidget(ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'u1@example.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'password1');
    final password = tester.widget<TextField>(find.byType(TextField).last);
    expect(password.onSubmitted, isNotNull);
    password.onSubmitted!('password1');
    password.onSubmitted!('password1');
    await tester.pump();
    expect(repo.signInCalls, 1);
    await tester.pumpWidget(const SizedBox());
    repo.login.complete(_user);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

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

  test('sign-out blocks new push saves while cleanup is in flight', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    auth.updateLocalProfile(_user);
    final pending = auth.signOut();
    expect(container.read(authProvider).isSigningOut, isTrue);
    expect(container.read(authProvider).profile?.id, 'u1');
    repo.clearToken.complete();
    await pending;
    expect(repo.signOutCalls, 1);
    expect(container.read(authProvider).profile, isNull);
    expect(container.read(authProvider).isSigningOut, isFalse);
  });

  test('a failed sign-out restores push eligibility for the existing session', () async {
    final repo = _AuthRepository()..signOutError = StateError('synthetic error');
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    auth.updateLocalProfile(_user);
    final pending = auth.signOut();
    repo.clearToken.complete();
    await expectLater(pending, throwsStateError);
    expect(container.read(authProvider).profile?.id, 'u1');
    expect(container.read(authProvider).isSigningOut, isFalse);
  });

  test('a new session is not signed out by old token cleanup', () async {
    final repo = _AuthRepository();
    final container = _container(repo);
    addTearDown(container.dispose);
    final auth = container.read(authProvider.notifier);
    auth.updateLocalProfile(_user);
    final pending = auth.signOut();
    auth.updateLocalProfile(_other);
    expect(container.read(authProvider).isSigningOut, isFalse);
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
