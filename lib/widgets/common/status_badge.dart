import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/enums.dart';

/// Pill badge for event / request statuses.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final EventStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      EventStatus.draft => (AppColors.surfaceMuted, AppColors.statusDraft),
      EventStatus.pendingReview =>
        (AppColors.warningSoft, AppColors.statusPending),
      EventStatus.approved =>
        (AppColors.successSoft, AppColors.statusApproved),
      EventStatus.rejected =>
        (AppColors.errorSoft, AppColors.statusRejected),
      EventStatus.cancelled =>
        (AppColors.surfaceMuted, AppColors.statusCancelled),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.md,
        vertical: AppDimensions.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
      ),
      child: Text(
        status.label,
        style: AppTextStyles.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
