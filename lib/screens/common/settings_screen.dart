import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/section_header.dart';

/// Notification preferences are saved to the signed-in profile. Delivery
/// still requires configured providers and device permission.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _saving = false;

  Future<void> _save({bool? push, bool? email}) async {
    final user = ref.read(currentUserProvider);
    if (user == null || _saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(authRepositoryProvider).updateNotificationPreferences(
        user.id, pushEnabled: push, emailEnabled: email,
      );
      if (!mounted || ref.read(currentUserProvider)?.id != user.id) return;
      ref.read(authProvider.notifier).updateLocalProfile(user.copyWith(
        pushEnabled: push, emailEnabled: email,
      ));
      context.showSuccess('Notification preferences saved.');
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        children: [
          Text('Notifications', style: AppTextStyles.headline),
          const VSpace(AppDimensions.md),
          AppCard(
            child: SwitchListTile(
              title: const Text('Push notifications'),
              subtitle: const Text('Requires device permission and configured push delivery.'),
              value: user?.pushEnabled ?? false,
              onChanged: user == null || _saving ? null : (v) => _save(push: v),
            ),
          ),
          const VSpace(AppDimensions.md),
          AppCard(
            child: SwitchListTile(
              title: const Text('Email notifications'),
              subtitle: const Text('Registration confirmations when email delivery is configured.'),
              value: user?.emailEnabled ?? false,
              onChanged: user == null || _saving ? null : (v) => _save(email: v),
            ),
          ),
          if (_saving) const Padding(
            padding: EdgeInsets.all(AppDimensions.md),
            child: Center(child: CircularProgressIndicator()),
          ),
          const VSpace(AppDimensions.xl),
          Text('About', style: AppTextStyles.headline),
          const VSpace(AppDimensions.md),
          const AppCard(child: ListTile(
            title: Text('EventPulse'),
            subtitle: Text('Version 1.0.0 · Release 1.0'),
            trailing: Icon(Icons.info_outline_rounded),
          )),
        ],
      ),
    );
  }
}
