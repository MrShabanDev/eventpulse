import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';

enum AppButtonVariant { primary, secondary, outline, danger, ghost }

/// Single button component for the whole app (no duplicate buttons).
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.width,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || isLoading;

    final child = isLoading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: _foreground(disabled),
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: AppDimensions.sm),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    final style = _style(disabled);

    switch (variant) {
      case AppButtonVariant.primary:
        return SizedBox(
          width: width,
          child: ElevatedButton(onPressed: disabled ? null : onPressed, style: style, child: child),
        );
      case AppButtonVariant.secondary:
        return SizedBox(
          width: width,
          child: FilledButton(
            onPressed: disabled ? null : onPressed,
            style: style.copyWith(
              backgroundColor: WidgetStatePropertyAll(_background(disabled)),
              foregroundColor: WidgetStatePropertyAll(_foreground(disabled)),
            ),
            child: child,
          ),
        );
      case AppButtonVariant.outline:
        return SizedBox(
          width: width,
          child: OutlinedButton(onPressed: disabled ? null : onPressed, style: style, child: child),
        );
      case AppButtonVariant.danger:
        return SizedBox(
          width: width,
          child: ElevatedButton(
            onPressed: disabled ? null : onPressed,
            style: style.copyWith(
              backgroundColor: const WidgetStatePropertyAll(AppColors.error),
              foregroundColor: const WidgetStatePropertyAll(Colors.white),
            ),
            child: child,
          ),
        );
      case AppButtonVariant.ghost:
        return TextButton(onPressed: disabled ? null : onPressed, style: style, child: child);
    }
  }

  Color _background(bool disabled) {
    if (disabled) return AppColors.primary.withValues(alpha: 0.5);
    return switch (variant) {
      AppButtonVariant.secondary => AppColors.primarySoft,
      _ => AppColors.primary,
    };
  }

  Color _foreground(bool disabled) {
    if (disabled) return Colors.white.withValues(alpha: 0.7);
    return switch (variant) {
      AppButtonVariant.secondary => AppColors.primary,
      AppButtonVariant.outline => AppColors.primary,
      AppButtonVariant.ghost => AppColors.primary,
      _ => Colors.white,
    };
  }

  ButtonStyle _style(bool disabled) {
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(
        Size.fromHeight(AppDimensions.buttonHeight),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppDimensions.lg),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        ),
      ),
      textStyle: WidgetStatePropertyAll(AppTextStyles.button),
      backgroundColor: WidgetStatePropertyAll(_background(disabled)),
      foregroundColor: WidgetStatePropertyAll(_foreground(disabled)),
      side: WidgetStatePropertyAll(
        variant == AppButtonVariant.outline
            ? const BorderSide(color: AppColors.primary)
            : BorderSide.none,
      ),
      elevation: const WidgetStatePropertyAll(0),
    );
  }
}
