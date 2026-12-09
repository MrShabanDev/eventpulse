import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Platform settings (FR-ADM-06). Changes are audit-logged (FR-ADM-07).
class AdminSettingsScreen extends ConsumerWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(platformSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Platform settings')),
      body: settingsAsync.when(
        data: (settings) {
          if (settings.isEmpty) {
            return const Center(
              child: Text('No settings configured yet.'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.lg),
            itemCount: settings.length,
            separatorBuilder: (_, __) => const VSpace(AppDimensions.md),
            itemBuilder: (context, i) {
              final setting = settings[i];
              return AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(setting.key, style: AppTextStyles.title),
                          if (setting.description != null)
                            Text(
                              setting.description!,
                              style: AppTextStyles.bodySmall,
                            ),
                          const SizedBox(height: 4),
                          Text(
                            setting.value,
                            style: AppTextStyles.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () async {
                        final value = await AppDialogs.input(
                          context: context,
                          title: 'Edit ${setting.key}',
                          hint: 'New value',
                          initialValue: setting.value,
                          validator: (value) {
                            final v = value?.trim() ?? '';
                            if (setting.key == 'registration_open' || setting.key == 'feedback_enabled') {
                              return v == 'true' || v == 'false' ? null : 'Enter true or false.';
                            }
                            if (setting.key == 'max_seats_per_request') {
                              return v == '2' || v == '3' ? null : 'Enter 2 or 3.';
                            }
                            if (setting.key == 'reminder_hours_before') {
                              final hours = int.tryParse(v);
                              return hours != null && hours >= 1 && hours <= 720 ? null : 'Enter 1–720 hours.';
                            }
                            return 'Unknown setting.';
                          },
                        );
                        if (value == null || !context.mounted) return;
                        try {
                          await ref
                              .read(adminRepositoryProvider)
                              .updateSetting(setting.key, value);
                          ref.invalidate(platformSettingsProvider);
                          if (context.mounted) {
                            context.showSuccess('Setting updated.');
                          }
                        } catch (e) {
                          if (context.mounted) {
                            context.showError(ErrorMessages.friendly(e));
                          }
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(message: ErrorMessages.friendly(e)),
      ),
    );
  }
}
