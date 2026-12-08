import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/section_header.dart';

/// App settings (notifications, language, about).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushEnabled = true;
  bool _emailEnabled = true;

  @override
  Widget build(BuildContext context) {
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
              subtitle: const Text('Registration and event updates'),
              value: _pushEnabled,
              onChanged: (v) => setState(() => _pushEnabled = v),
            ),
          ),
          const VSpace(AppDimensions.md),
          AppCard(
            child: SwitchListTile(
              title: const Text('Email notifications'),
              subtitle: const Text('Confirmations and reminders'),
              value: _emailEnabled,
              onChanged: (v) => setState(() => _emailEnabled = v),
            ),
          ),
          const VSpace(AppDimensions.xl),
          Text('About', style: AppTextStyles.headline),
          const VSpace(AppDimensions.md),
          AppCard(
            child: ListTile(
              title: const Text('EventPulse'),
              subtitle: const Text('Version 1.0.0 · Release 1.0'),
              trailing: const Icon(Icons.info_outline_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
