import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import 'ep_card.dart';

/// A count with a descriptive label, used by discovery and admin dashboards.
class EPMetricTile extends StatelessWidget {
  const EPMetricTile({
    super.key,
    required this.value,
    required this.label,
    this.icon,
    this.dark = false,
    this.onTap,
  });

  final String value;
  final String label;
  final IconData? icon;
  final bool dark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTextStyles.h1.copyWith(
                  color: dark ? AppColors.white : AppColors.abyss,
                ),
              ),
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: dark ? AppColors.paleMint : AppColors.deepTeal,
                ),
              ),
            ],
          ),
        ),
        if (icon != null) ...[
          const SizedBox(width: 8),
          Icon(icon, color: dark ? AppColors.mint : AppColors.teal),
        ],
      ],
    );
    if (dark) {
      return EPDarkCard(
        radius: AppDimensions.radiusXl,
        padding: const EdgeInsets.all(AppDimensions.lg),
        onTap: onTap,
        child: content,
      );
    }
    return EPCard(
      color: AppColors.accentSoft,
      padding: const EdgeInsets.all(AppDimensions.lg),
      onTap: onTap,
      child: content,
    );
  }
}
