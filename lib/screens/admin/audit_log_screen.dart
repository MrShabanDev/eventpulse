import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Administrative activity records (FR-ADM-07, Section 11.6).
/// Read-only for admins; ordinary users cannot modify audit records.
class AuditLogScreen extends ConsumerWidget {
  const AuditLogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logAsync = ref.watch(auditLogProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Audit log')),
      body: logAsync.when(
        data: (records) {
          if (records.isEmpty) {
            return const EmptyState(
              title: 'No activity yet',
              message: 'Administrative actions will be recorded here.',
              icon: Icons.history_rounded,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.lg),
            itemCount: records.length,
            separatorBuilder: (_, __) => const VSpace(AppDimensions.md),
            itemBuilder: (context, i) {
              final record = records[i];
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.action, style: AppTextStyles.title),
                    const SizedBox(height: 4),
                    Text(
                      'By ${record.adminName ?? 'Admin'} · '
                      '${Formatters.dateTime(record.createdAt)}',
                      style: AppTextStyles.bodySmall,
                    ),
                    if (record.details != null &&
                        record.details!.isNotEmpty) ...[
                      const VSpace(AppDimensions.sm),
                      Text(
                        record.details!,
                        style: AppTextStyles.bodyMedium,
                      ),
                    ],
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
