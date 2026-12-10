import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:supabase_flutter/supabase_flutter.dart' as supabase_auth show AuthState;

import 'core/config/app_config.dart';
import 'core/services/push_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_colors.dart';
import 'models/user_profile.dart';
import 'providers/auth_provider.dart';
import 'providers/data_providers.dart';
import 'routing/app_router.dart';
import 'routing/app_routes.dart';

/// Background FCM handler — must be a top-level function.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  await PushNotificationService.backgroundHandler(message);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase is optional at startup: the app must still launch (and show
  // the setup screen) when Firebase/Supabase are not yet configured.
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase init skipped: $e');
  }

  if (AppConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  }

  runApp(const ProviderScope(child: EventPulseApp()));
}

class EventPulseApp extends ConsumerStatefulWidget {
  const EventPulseApp({super.key});

  @override
  ConsumerState<EventPulseApp> createState() => _EventPulseAppState();
}

class _EventPulseAppState extends ConsumerState<EventPulseApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final GoRouter _router;
  StreamSubscription<String>? _tokenUpdates;
  StreamSubscription<RemoteMessage>? _foregroundMessages;
  StreamSubscription<supabase_auth.AuthState>? _authChanges;
  int _pushGeneration = 0;
  bool _passwordRecovery = false;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.create(
      isAuthenticated: () => ref.read(authProvider).isAuthenticated,
      currentRole: () => ref.read(authProvider).role,
    );
    if (AppConfig.isSupabaseConfigured) {
      _authChanges = Supabase.instance.client.auth.onAuthStateChange.listen((change) async {
        if (!mounted) return;
        if (change.event == AuthChangeEvent.passwordRecovery) {
          _passwordRecovery = true;
          _router.go(AppRoutes.resetPassword);
        } else if (change.event == AuthChangeEvent.signedIn && !_passwordRecovery) {
          final currentId = ref.read(currentUserProvider)?.id;
          final incomingId = change.session?.user.id;
          if (currentId == null || (incomingId != null && incomingId != currentId)) {
            if (currentId != null) {
              // A deep link can replace the Supabase user without visiting the
              // sign-out screen. Hide the old profile before loading the new one.
              ref.read(authProvider.notifier).clearLocalSession();
              _router.go(AppRoutes.login);
            }
            await ref.read(authProvider.notifier).restoreSession();
            if (mounted && ref.read(authProvider).isAuthenticated) _router.go(AppRoutes.home);
          }
        } else if (change.event == AuthChangeEvent.signedOut) {
          _passwordRecovery = false;
          final wasAuthenticated = ref.read(authProvider).isAuthenticated;
          // Also invalidate an in-flight restore/sign-in with no profile yet.
          ref.read(authProvider.notifier).clearLocalSession();
          if (wasAuthenticated) _router.go(AppRoutes.login);
        }
      });
    }
  }

  void _configurePush(UserProfile? user) {
    final generation = ++_pushGeneration;
    unawaited(_tokenUpdates?.cancel());
    unawaited(_foregroundMessages?.cancel());
    _tokenUpdates = null;
    _foregroundMessages = null;
    if (user == null || !user.pushEnabled || Firebase.apps.isEmpty) return;

    bool isCurrentPushSession() => mounted && generation == _pushGeneration &&
        !ref.read(authProvider).isSigningOut && ref.read(currentUserProvider)?.id == user.id;

    Future<void> saveToken(String token) async {
      if (!isCurrentPushSession()) return;
      try {
        await ref.read(authRepositoryProvider).saveFcmToken(user.id, token);
      } catch (_) {
        // Push setup failure must not make authentication appear to fail.
        debugPrint('Unable to save the push token.');
      }
    }

    Future<void> setup() async {
      try {
        final messaging = FirebaseMessaging.instance;
        final token = await PushNotificationService(messaging).initialize();
        if (!isCurrentPushSession()) return;
        if (token != null) await saveToken(token);
        if (!isCurrentPushSession()) return;
        _tokenUpdates = messaging.onTokenRefresh.listen((value) => unawaited(saveToken(value)));
        _foregroundMessages = FirebaseMessaging.onMessage.listen((message) {
          if (!isCurrentPushSession()) return;
          ref.invalidate(notificationsProvider);
          final title = message.notification?.title;
          final body = message.notification?.body;
          if (title != null || body != null) {
            _messenger.currentState?.showSnackBar(SnackBar(content: Text([title, body].whereType<String>().join(' · '))));
          }
        });
      } catch (_) {
        // Firebase is optional until the platform files and keys are configured.
        debugPrint('Push notifications could not be initialized.');
      }
    }

    unawaited(setup());
  }

  @override
  void dispose() {
    _pushGeneration++;
    unawaited(_tokenUpdates?.cancel());
    unawaited(_foregroundMessages?.cancel());
    unawaited(_authChanges?.cancel());
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (previous?.profile?.id != next.profile?.id ||
          previous?.profile?.pushEnabled != next.profile?.pushEnabled ||
          previous?.isSigningOut != next.isSigningOut) {
        _configurePush(next.isSigningOut ? null : next.profile);
      }
    });
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scaffoldMessengerKey: _messenger,
      builder: (context, child) => DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: child ?? const SizedBox.shrink(),
      ),
      routerConfig: _router,
    );
  }
}
