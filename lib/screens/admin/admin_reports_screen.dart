import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Reported events review (FR-ADM-05).
class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(openReportsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Reported events')),
      body: reportsAsync.when(
        data: (reports) {
          if (reports.isEmpty) {
            return const EmptyState(
              title: 'No open reports',
              message: 'User reports will appear here for review.',
              icon: Icons.flag_outlined,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.lg),
            itemCount: reports.length,
            separatorBuilder: (_, __) => const VSpace(AppDimensions.md),
            itemBuilder: (context, i) {
              final report = reports[i];
              return AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.eventTitle ?? 'Event',
                      style: AppTextStyles.title,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Reported by ${report.reporterName ?? 'a user'} · '
                      '${Formatters.relative(report.createdAt)}',
                      style: AppTextStyles.bodySmall,
                    ),
                    const VSpace(AppDimensions.sm),
                    Text(
                      report.reason,
                      style: AppTextStyles.bodyMedium,
                    ),
                    if (report.comment != null &&
                        report.comment!.isNotEmpty) ...[
                      const VSpace(AppDimensions.sm),
                      Text(
                        report.comment!,
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                    const VSpace(AppDimensions.md),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Dismiss',
                            variant: AppButtonVariant.outline,
                            onPressed: () async {
                              try {
                                await ref
                                    .read(reportRepositoryProvider)
                                    .setStatus(report.id, 'dismissed');
                                ref.invalidate(openReportsProvider);
                                if (context.mounted) {
                                  context.showSuccess('Report dismissed.');
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  context.showError(
                                    ErrorMessages.friendly(e),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                        const HSpace(AppDimensions.md),
                        Expanded(
                          child: AppButton(
                            label: 'Mark resolved',
                            onPressed: () async {
                              try {
                                await ref
                                    .read(reportRepositoryProvider)
                                    .setStatus(report.id, 'resolved');
                                ref.invalidate(openReportsProvider);
                                if (context.mounted) {
                                  context.showSuccess('Report resolved.');
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  context.showError(
                                    ErrorMessages.friendly(e),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                      ],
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
