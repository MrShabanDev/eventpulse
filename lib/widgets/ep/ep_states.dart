import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import 'ep_button.dart';

/// Orbit rings decoration (Batch 1 background motif).
class EPOrbitRings extends StatelessWidget {
  final double size;
  final Color color;

  const EPOrbitRings({super.key, this.size = 320, this.color = AppColors.teal});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (double f in [1.0, 0.72, 0.45])
            Container(
              width: size * f,
              height: size * f,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color.withOpacity(0.14), width: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// Centralized empty state — orbit rings, icon, title, message, action.
class EPEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? action;

  const EPEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                const EPOrbitRings(size: 200),
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Icon(icon, size: 36, color: AppColors.teal),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.xxl),
            Text(title, style: AppTextStyles.h2, textAlign: TextAlign.center),
            const SizedBox(height: AppDimensions.sm),
            Text(
              message,
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null || action != null) ...[
              const SizedBox(height: AppDimensions.xxl),
              action ??
                  EPOutlineButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

/// Centralized error state — dark icon, title, message, reference, retry.
class EPErrorState extends StatelessWidget {
  final String title;
  final String message;
  final String? reference;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;

  const EPErrorState({
    super.key,
    this.title = 'Something went wrong',
    this.message = 'We couldn\'t load this. Try again in a moment.',
    this.reference,
    this.onRetry,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppColors.abyss,
                shape: BoxShape.circle,
                boxShadow: AppColors.deepShadow,
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                size: 40,
                color: AppColors.mint,
              ),
            ),
            const SizedBox(height: AppDimensions.xxl),
            Text(title, style: AppTextStyles.h2, textAlign: TextAlign.center),
            const SizedBox(height: AppDimensions.sm),
            Text(
              message,
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (reference != null) ...[
              const SizedBox(height: AppDimensions.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'Reference $reference',
                  style: AppTextStyles.caption,
                ),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: AppDimensions.xxl),
              EPPrimaryButton(
                label: 'Try again',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
              ),
            ],
            if (onBack != null) ...[
              const SizedBox(height: AppDimensions.md),
              EPOutlineButton(label: 'Back', onPressed: onBack),
            ],
          ],
        ),
      ),
    );
  }
}

/// Skeleton loading placeholder (Batch 8 loading state).
class EPLoadingState extends StatelessWidget {
  final String? message;

  const EPLoadingState({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.xxl),
        child: Column(
          children: [
            for (int i = 0; i < 4; i++) ...[
              Container(
                height: i == 0 ? 18 : 64,
                width: i == 0 ? 140 : double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                ),
              ),
              const SizedBox(height: AppDimensions.md),
            ],
            if (message != null)
              Text(
                message!,
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen spinner with message.
class EPSpinner extends StatelessWidget {
  final String? message;
  final bool onDark;

  const EPSpinner({super.key, this.message, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: onDark ? AppColors.mint : AppColors.teal,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: AppDimensions.md),
            Text(message!, style: AppTextStyles.caption.copyWith(color: onDark ? AppColors.white : AppColors.textSecondary)),
          ],
        ],
      ),
    );
  }
}
