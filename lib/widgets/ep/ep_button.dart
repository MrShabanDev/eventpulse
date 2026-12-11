import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';

/// Variants from the Batch 1 and Batch 8 component sheets.
enum EPButtonVariant { primary, outline, danger, mint, ghost }

/// Shared, keyboard-accessible button. The button remains at least 48 logical
/// pixels tall, grows for large text and respects the reduce-motion setting.
class EPButton extends StatefulWidget {
  const EPButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = EPButtonVariant.primary,
    this.icon,
    this.trailingIcon,
    this.isLoading = false,
    this.fullWidth = true,
    this.height,
    this.disabledBackgroundColor,
    this.disabledForegroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final EPButtonVariant variant;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool fullWidth;
  final double? height;

  /// Optional opaque, high-contrast treatment for a disabled action.
  /// Without an override the existing dimmed style remains unchanged.
  final Color? disabledBackgroundColor;
  final Color? disabledForegroundColor;

  @override
  State<EPButton> createState() => _EPButtonState();
}

class _EPButtonState extends State<EPButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.isLoading;
    final useDisabledColors = !enabled && !widget.isLoading &&
        widget.disabledBackgroundColor != null;
    final foreground = useDisabledColors
        ? widget.disabledForegroundColor ?? AppColors.deepTeal
        : switch (widget.variant) {
            EPButtonVariant.primary || EPButtonVariant.danger => AppColors.white,
            EPButtonVariant.mint => AppColors.abyss,
            EPButtonVariant.outline || EPButtonVariant.ghost => AppColors.teal,
          };
    final gradient = useDisabledColors
        ? null
        : switch (widget.variant) {
            EPButtonVariant.primary => AppColors.primaryGradient,
            EPButtonVariant.danger => AppColors.abyssGradient,
            EPButtonVariant.mint => const LinearGradient(
              colors: [AppColors.mint, AppColors.paleMint],
            ),
            EPButtonVariant.outline || EPButtonVariant.ghost => null,
          };
    final border = widget.variant == EPButtonVariant.outline
        ? Border.all(color: AppColors.teal)
        : null;
    final shadow = !enabled
        ? null
        : switch (widget.variant) {
            EPButtonVariant.primary => AppColors.buttonShadow,
            EPButtonVariant.danger => AppColors.deepShadow,
            EPButtonVariant.mint => AppColors.mintShadow,
            _ => null,
          };
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 140);
    final label = widget.isLoading
        ? Semantics(
            label: '${widget.label}, loading',
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: foreground,
              ),
            ),
          )
        : Row(
            mainAxisSize: widget.fullWidth
                ? MainAxisSize.max
                : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 20, color: foreground),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.button.copyWith(color: foreground),
                ),
              ),
              if (widget.trailingIcon != null) ...[
                const SizedBox(width: 8),
                Icon(widget.trailingIcon, size: 20, color: foreground),
              ],
            ],
          );

    return AnimatedScale(
      scale: enabled && _pressed ? 0.97 : 1,
      duration: duration,
      child: Opacity(
        opacity: enabled || widget.isLoading || useDisabledColors ? 1 : 0.5,
        child: Container(
          width: widget.fullWidth ? double.infinity : null,
          decoration: BoxDecoration(
            color: useDisabledColors ? widget.disabledBackgroundColor : null,
            gradient: gradient,
            border: border,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            boxShadow: shadow,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              onTap: enabled ? widget.onPressed : null,
              onHighlightChanged: enabled
                  ? (value) => setState(() => _pressed = value)
                  : null,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (widget.height ?? AppDimensions.buttonHeight)
                      .clamp(AppDimensions.touchTarget, double.infinity)
                      .toDouble(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.lg,
                    vertical: AppDimensions.md,
                  ),
                  child: Center(
                    widthFactor: widget.fullWidth ? null : 1,
                    // Shrink-wrap vertically when used in a bounded row (for
                    // example a sticky action bar), while the surrounding
                    // minHeight still preserves the touch target.
                    heightFactor: 1,
                    child: label,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class EPPrimaryButton extends EPButton {
  const EPPrimaryButton({
    super.key,
    required super.label,
    required super.onPressed,
    super.icon,
    super.trailingIcon,
    super.isLoading,
    super.fullWidth,
    super.height,
    super.disabledBackgroundColor,
    super.disabledForegroundColor,
  }) : super(variant: EPButtonVariant.primary);
}

class EPOutlineButton extends EPButton {
  const EPOutlineButton({
    super.key,
    required super.label,
    required super.onPressed,
    super.icon,
    super.trailingIcon,
    super.isLoading,
    super.fullWidth,
    super.height,
  }) : super(variant: EPButtonVariant.outline);
}

class EPDangerButton extends EPButton {
  const EPDangerButton({
    super.key,
    required super.label,
    required super.onPressed,
    super.icon,
    super.trailingIcon,
    super.isLoading,
    super.fullWidth,
    super.height,
  }) : super(variant: EPButtonVariant.danger);
}

class EPMintButton extends EPButton {
  const EPMintButton({
    super.key,
    required super.label,
    required super.onPressed,
    super.icon,
    super.trailingIcon,
    super.isLoading,
    super.fullWidth,
    super.height,
  }) : super(variant: EPButtonVariant.mint);
}
