import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Reported events review (FR-ADM-05).
class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen> {
  final Set<String> _busy = {};

  Future<void> _decide(String reportId, String status) async {
    final userId = ref.read(currentUserProvider)?.id;
    if (_busy.contains(reportId) || userId == null) return;
    final repository = ref.read(reportRepositoryProvider);
    setState(() => _busy.add(reportId));
    try {
      await repository.setStatus(reportId, status);
      if (!mounted || ref.read(currentUserProvider)?.id != userId) return;
      ref.invalidate(openReportsProvider);
      context.showSuccess(status == 'resolved' ? 'Report resolved.' : 'Report dismissed.');
    } catch (e) {
      if (mounted && ref.read(currentUserProvider)?.id == userId) {
        if (e is StateError) {
          ref.invalidate(openReportsProvider);
          context.showError('This report is no longer open.');
        } else {
          context.showError(ErrorMessages.friendly(e));
        }
      }
    } finally {
      if (mounted) setState(() => _busy.remove(reportId));
    }
  }

  @override
  Widget build(BuildContext context) {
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
                            isLoading: _busy.contains(report.id),
                            onPressed: () => _decide(report.id, 'dismissed'),
                          ),
                        ),
                        const HSpace(AppDimensions.md),
                        Expanded(
                          child: AppButton(
                            label: 'Mark resolved',
                            isLoading: _busy.contains(report.id),
                            onPressed: () => _decide(report.id, 'resolved'),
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
