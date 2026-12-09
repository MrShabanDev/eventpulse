import 'package:shared_preferences/shared_preferences.dart';

/// Only a local presentation preference; no account or backend state is stored.
class OnboardingService {
  static const _key = 'eventpulse_onboarding_seen';

  Future<bool> hasSeenOnboarding() async =>
      (await SharedPreferences.getInstance()).getBool(_key) ?? false;

  Future<void> complete() async {
    final saved = await (await SharedPreferences.getInstance()).setBool(_key, true);
    if (!saved) throw StateError('Could not save onboarding preference.');
  }
}
