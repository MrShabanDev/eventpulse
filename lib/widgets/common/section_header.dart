import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';

/// Section title + optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppTextStyles.headline)),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Vertical spacing helper.
class VSpace extends StatelessWidget {
  const VSpace(this.height, {super.key});
  final double height;

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: height);
}

/// Horizontal spacing helper.
class HSpace extends StatelessWidget {
  const HSpace(this.width, {super.key});
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(width: width);
}

/// Responsive horizontal padding wrapper.
class ScreenPadding extends StatelessWidget {
  const ScreenPadding({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.lg,
        vertical: AppDimensions.md,
      ),
      child: child,
    );
  }
}
