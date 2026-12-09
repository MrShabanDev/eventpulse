import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../ep/ep_card.dart';

/// Compatibility adapter for the shared EP card surface.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppDimensions.lg),
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) =>
      EPCard(onTap: onTap, padding: padding, child: child);
}
