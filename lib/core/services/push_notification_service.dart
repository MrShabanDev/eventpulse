import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

/// Firebase Cloud Messaging integration (FR-NTF-06, IF-SW-05).
///
/// FCM is used ONLY for push delivery — never as the database or auth
/// system. In-app notifications live in Supabase `notifications` and are
/// rendered by the Notifications screen (FR-NTF-07).
class PushNotificationService {
  PushNotificationService(this._messaging);
  final FirebaseMessaging _messaging;

  /// Requests permission and returns the device token (stored on the
  /// profile so Edge Functions can target this device).
  Future<String?> initialize() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      return null;
    }
    return _messaging.getToken();
  }

  /// Foreground messages are surfaced as in-app banners; the authoritative
  /// copy is always the Supabase notification row.
  void onForegroundMessage(
    void Function(RemoteMessage message) handler,
  ) {
    FirebaseMessaging.onMessage.listen(handler);
  }

  /// Background handler MUST be a top-level function (see main.dart).
  static Future<void> backgroundHandler(RemoteMessage message) async {
    // No heavy work here — notification rows are the source of truth.
    debugPrint('FCM background message: ${message.messageId}');
  }
}
