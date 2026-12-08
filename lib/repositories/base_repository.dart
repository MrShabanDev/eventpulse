import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';

/// Shared Supabase access + configuration guard.
///
/// Every repository extends this so "backend not configured" is handled
/// consistently (setup screen) instead of crashing.
abstract class BaseRepository {
  SupabaseClient get client {
    if (!AppConfig.isSupabaseConfigured) {
      throw ConfigException(
        'Supabase is not configured. Pass --dart-define=SUPABASE_URL=... '
        'and --dart-define=SUPABASE_ANON_KEY=... (see README).',
      );
    }
    return Supabase.instance.client;
  }

  String? get currentUserId => AppConfig.isSupabaseConfigured
      ? Supabase.instance.client.auth.currentUser?.id
      : null;
}
