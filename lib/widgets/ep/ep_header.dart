import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';

class EPHeader extends StatelessWidget {
  const EPHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.dark = false,
  });
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final titleColor = dark ? AppColors.white : AppColors.textPrimary;
    return Row(
      children: [
        if (onBack != null) ...[
          EPActionButton(
            icon: Icons.arrow_back_ios_new_rounded,
            label: 'Back',
            onTap: onBack,
            dark: dark,
          ),
          const SizedBox(width: AppDimensions.md),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.h2.copyWith(color: titleColor)),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: AppTextStyles.caption.copyWith(
                    color: dark ? AppColors.paleMint : AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class EPActionButton extends StatelessWidget {
  const EPActionButton({
    super.key,
    required this.icon,
    this.label = 'Action',
    this.onTap,
    this.dark = false,
    this.hasDot = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool dark;
  final bool hasDot;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppDimensions.radiusMd);
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: dark ? AppColors.deepTeal : AppColors.surface,
        borderRadius: radius,
        border: Border.all(
          color: dark ? AppColors.glassBorderDark : AppColors.border,
        ),
        boxShadow: dark ? null : AppColors.cardShadow,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          IconButton(
            tooltip: label,
            onPressed: onTap,
            icon: Icon(
              icon,
              size: 21,
              color: dark ? AppColors.white : AppColors.textPrimary,
            ),
          ),
          if (hasDot)
            const Positioned(
              top: 9,
              right: 10,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.emerald,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(width: 8, height: 8),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class EPAvatar extends StatelessWidget {
  const EPAvatar({
    super.key,
    required this.name,
    this.size = 48,
    this.dark = false,
  });
  final String name;
  final double size;
  final bool dark;

  String get _initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    return parts.length == 1
        ? parts.first[0].toUpperCase()
        : (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: dark ? AppColors.deepTeal : AppColors.abyss,
      border: Border.all(color: AppColors.mint, width: 2),
    ),
    child: Text(
      _initials,
      style: AppTextStyles.label.copyWith(
        color: AppColors.mint,
        fontSize: size * 0.32,
      ),
    ),
  );
}
