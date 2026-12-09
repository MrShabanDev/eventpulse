import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../models/enums.dart';
import '../../models/event_report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../widgets/ep/ep.dart';

/// Administrator review of individual user reports, with bounded history.
class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen> {
  final Set<String> _busy = {};
  int _segment = 0;

  Future<void> _decide(String reportId, String status) async {
    final userId = ref.read(currentUserProvider)?.id;
    if (_busy.contains(reportId) || userId == null) return;
    final repository = ref.read(reportRepositoryProvider);
    setState(() => _busy.add(reportId));
    try {
      await repository.setStatus(reportId, status);
      if (!mounted || ref.read(currentUserProvider)?.id != userId) return;
      ref.invalidate(openReportsProvider);
      ref.invalidate(closedReportsProvider);
      context.showSuccess(status == 'resolved' ? 'Report resolved.' : 'Report dismissed.');
    } catch (error) {
      if (mounted && ref.read(currentUserProvider)?.id == userId) {
        if (error is StateError) {
          ref.invalidate(openReportsProvider);
          ref.invalidate(closedReportsProvider);
          context.showError('This report is no longer open.');
        } else {
          context.showError(ErrorMessages.friendly(error));
        }
      }
    } finally {
      if (mounted) setState(() => _busy.remove(reportId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final open = ref.watch(openReportsProvider);
    final closed = _segment == 1 ? ref.watch(closedReportsProvider) : null;
    final current = closed ?? open;
    final openCount = open.valueOrNull?.length;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(openReportsProvider);
                ref.invalidate(closedReportsProvider);
                try {
                  if (_segment == 0) {
                    await ref.read(openReportsProvider.future);
                  } else {
                    await ref.read(closedReportsProvider.future);
                  }
                } catch (_) {
                  // The selected list displays its own retry state.
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  EPHeader(title: 'Reported events', subtitle: 'Reports waiting for review', onBack: () => context.pop()),
                  const SizedBox(height: 20),
                  EPSegmentedControl(
                    options: [openCount == null ? 'Open' : 'Open · $openCount', 'Closed'],
                    selectedIndex: _segment,
                    onChanged: (value) => setState(() => _segment = value),
                  ),
                  const SizedBox(height: 18),
                  current.when(
                    loading: () => const EPLoadingState(message: 'Loading reports…'),
                    error: (error, _) => EPErrorState(
                      message: ErrorMessages.friendly(error),
                      onRetry: () {
                        if (_segment == 0) {
                          ref.invalidate(openReportsProvider);
                        } else {
                          ref.invalidate(closedReportsProvider);
                        }
                      },
                    ),
                    data: (reports) {
                      if (reports.isEmpty) {
                        return EPEmptyState(
                          title: _segment == 0 ? 'No open reports' : 'No closed reports',
                          message: _segment == 0
                              ? 'User reports will appear here for review.'
                              : 'Resolved and dismissed reports will appear here.',
                          icon: Icons.flag_outlined,
                        );
                      }
                      return Column(children: [
                        for (final report in reports) ...[
                          _reportCard(report),
                          const SizedBox(height: 10),
                        ],
                      ]);
                    },
                  ),
                  const SizedBox(height: 6),
                  EPCard(
                    color: AppColors.accentSoft,
                    elevated: false,
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.shield_outlined, color: AppColors.teal),
                      const SizedBox(width: 12),
                      Expanded(child: Text('Reports are reviewed by an administrator under the reporting policy.', style: AppTextStyles.bodyMedium)),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _reportCard(EventReport report) {
    final isOpen = report.status == ReportStatus.open;
    return EPCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: AppColors.accentSoft, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.flag_outlined, color: AppColors.teal),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(report.eventTitle ?? 'Event', style: AppTextStyles.title),
            const SizedBox(height: 3),
            Text('Reported by ${report.reporterName ?? 'a user'} · ${Formatters.relative(report.createdAt)}', style: AppTextStyles.caption),
          ])),
          const SizedBox(width: 8),
          if (isOpen) EPPill.pending('Open')
          else EPPill.neutral(report.status == ReportStatus.resolved ? 'Resolved' : 'Dismissed'),
        ]),
        const SizedBox(height: 12),
        Text(report.reason, style: AppTextStyles.bodyMedium),
        if (report.comment != null && report.comment!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(report.comment!, style: AppTextStyles.caption),
        ],
        if (isOpen) ...[
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, constraints) {
            final dismiss = EPOutlineButton(label: 'Dismiss', isLoading: _busy.contains(report.id),
              onPressed: _busy.contains(report.id) ? null : () => _decide(report.id, 'dismissed'));
            final resolve = EPPrimaryButton(label: 'Mark resolved', isLoading: _busy.contains(report.id),
              onPressed: _busy.contains(report.id) ? null : () => _decide(report.id, 'resolved'));
            if (constraints.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(1) > 1.3) {
              return Column(children: [dismiss, const SizedBox(height: 8), resolve]);
            }
            return Row(children: [Expanded(child: dismiss), const SizedBox(width: 10), Expanded(child: resolve)]);
          }),
        ],
      ]),
    );
  }
}
