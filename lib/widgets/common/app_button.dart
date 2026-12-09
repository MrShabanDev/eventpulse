import 'package:flutter/material.dart';

import '../ep/ep_button.dart';

enum AppButtonVariant { primary, secondary, outline, danger, ghost }

/// Compatibility adapter for screens written before the EP component library.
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
    final button = EPButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      isLoading: isLoading,
      fullWidth: width == null,
      variant: switch (variant) {
        AppButtonVariant.primary => EPButtonVariant.primary,
        AppButtonVariant.secondary => EPButtonVariant.mint,
        AppButtonVariant.outline => EPButtonVariant.outline,
        AppButtonVariant.danger => EPButtonVariant.danger,
        AppButtonVariant.ghost => EPButtonVariant.ghost,
      },
    );
    return width == null ? button : SizedBox(width: width, child: button);
  }
}
