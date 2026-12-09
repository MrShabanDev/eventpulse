/// Central application configuration.
///
/// Values are supplied at build/run time via `--dart-define` so that no
/// secret or project-specific value is hard-coded in source control.
///
/// Example:
/// ```bash
/// flutter run \
///   --dart-define=SUPABASE_URL=https://your-project.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=your-anon-key
/// ```
///
/// The anon key is a public client key (safe for mobile builds). The
/// service-role key must NEVER be placed here or in the client app
/// (NFR-SEC-05). It belongs only in Supabase Edge Function secrets.
class AppConfig {
  AppConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String appName = 'EventPulse';
  static const String appVersion = '1.0.0';

  /// Storage bucket for event posters (created by supabase/schema.sql).
  static const String posterBucket = 'posters';

  /// Public shareable event link base (FR-SHR-02 / FR-SHR-03).
  /// Point this at your hosted public event page when available.
  static const String publicEventLinkBase = String.fromEnvironment(
    'PUBLIC_EVENT_LINK_BASE',
    defaultValue: '',
  );

  /// The public link is optional until a real public event page is deployed.
  static String? eventLink(String eventId) {
    final base = publicEventLinkBase.trim();
    final uri = Uri.tryParse(base);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
    return '${base.replaceFirst(RegExp(r'/+$'), '')}/${Uri.encodeComponent(eventId)}';
  }

  /// Whether Supabase has been configured for this build.
  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

/// Thrown when a backend operation is attempted before Supabase is
/// configured. UI layers convert this into the setup-required screen
/// instead of showing a misleading generic error.
class ConfigException implements Exception {
  ConfigException(this.message);
  final String message;

  @override
  String toString() => 'ConfigException: $message';
}
