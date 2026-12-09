import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/enums.dart';

class EPChip extends StatelessWidget {
  const EPChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppDimensions.radiusFull);
    return Semantics(
      selected: selected,
      child: AnimatedContainer(
        duration: MediaQuery.of(context).disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? AppColors.teal : AppColors.surface,
          borderRadius: radius,
          border: Border.all(
            color: selected ? AppColors.teal : AppColors.border,
          ),
          boxShadow: selected ? AppColors.cardShadow : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppDimensions.chipHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.xl,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(
                        icon,
                        size: 18,
                        color: selected ? AppColors.white : AppColors.teal,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      style: AppTextStyles.label.copyWith(
                        color: selected
                            ? AppColors.white
                            : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact non-interactive badge. States have both text and an icon so that
/// meaning is never conveyed by colour alone.
class EPPill extends StatelessWidget {
  const EPPill({
    super.key,
    required this.label,
    this.icon,
    required this.background,
    required this.foreground,
    this.outlined = false,
  });

  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;
  final bool outlined;

  factory EPPill.approved(String label) => EPPill(
    label: label,
    icon: Icons.check_rounded,
    background: AppColors.mint,
    foreground: AppColors.abyss,
  );

  factory EPPill.pending(String label) => EPPill(
    label: label,
    icon: Icons.hourglass_top_rounded,
    background: AppColors.mist,
    foreground: AppColors.deepTeal,
    outlined: true,
  );

  factory EPPill.rejected(String label) => EPPill(
    label: label,
    icon: Icons.close_rounded,
    background: AppColors.abyss,
    foreground: AppColors.white,
  );

  factory EPPill.draft(String label) => EPPill(
    label: label,
    icon: Icons.edit_outlined,
    background: AppColors.accentSoft,
    foreground: AppColors.deepTeal,
  );

  factory EPPill.full(String label) => EPPill.rejected(label);
  factory EPPill.registered(String label) => EPPill.approved(label);

  factory EPPill.neutral(String label, {IconData? icon}) => EPPill(
    label: label,
    icon: icon,
    background: AppColors.accentSoft,
    foreground: AppColors.deepTeal,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppDimensions.pillHeight),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
        border: outlined
            ? Border.all(color: foreground.withOpacity(0.5))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EPStatusBadge extends StatelessWidget {
  const EPStatusBadge({super.key, required this.status});
  final EventStatus status;

  @override
  Widget build(BuildContext context) => switch (status) {
    EventStatus.draft => EPPill.draft(status.label),
    EventStatus.pendingReview => EPPill.pending(status.label),
    EventStatus.approved => EPPill.approved(status.label),
    EventStatus.rejected ||
    EventStatus.cancelled => EPPill.rejected(status.label),
  };
}
