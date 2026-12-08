import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Attendance report (FR-RPT-01..05, UC-07).
/// Percentage = (Checked-in / Confirmed registrations) × 100,
/// one decimal place; N/A when there are no registrations.
class AttendanceReportScreen extends ConsumerWidget {
  const AttendanceReportScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance report')),
      body: FutureBuilder(
        future: Future.wait([
          ref.read(eventRepositoryProvider).getById(eventId),
          ref
              .read(registrationRepositoryProvider)
              .registrationsForEvent(eventId),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading report…');
          }
          if (snapshot.hasError) {
            return ErrorState(
              message: ErrorMessages.friendly(snapshot.error!),
            );
          }
          final event = snapshot.data![0] as dynamic;
          final registrations = snapshot.data![1] as List<dynamic>;
          final total = registrations.length;
          final checkedIn =
              registrations.where((r) => (r.checkedIn as bool)).length;
          final pct = Formatters.attendanceLabel(
            checkedIn: checkedIn,
            registrations: total,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(event.title as String, style: AppTextStyles.headline),
                const VSpace(AppDimensions.lg),
                Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        context,
                        icon: Icons.people_rounded,
                        label: 'Registrations',
                        value: '$total',
                        color: AppColors.primary,
                      ),
                    ),
                    const HSpace(AppDimensions.md),
                    Expanded(
                      child: _statCard(
                        context,
                        icon: Icons.check_circle_rounded,
                        label: 'Checked in',
                        value: '$checkedIn',
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
                const VSpace(AppDimensions.md),
                _statCard(
                  context,
                  icon: Icons.pie_chart_rounded,
                  label: 'Attendance',
                  value: pct,
                  color: AppColors.accent,
                ),
                const VSpace(AppDimensions.lg),
                if (total > 0)
                  LinearProgressIndicator(
                    value: checkedIn / total,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusFull,
                    ),
                  ),
                const VSpace(AppDimensions.lg),
                Text(
                  'Formula: (Checked-in ÷ Confirmed registrations) × 100',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return AppCard(
      child: Column(
        children: [
          Icon(icon, size: 32, color: color),
          const VSpace(AppDimensions.sm),
          Text(value, style: AppTextStyles.displayLarge),
          Text(label, style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}
