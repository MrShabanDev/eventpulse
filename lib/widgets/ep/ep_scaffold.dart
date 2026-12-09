import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';

/// Shared screen scaffold — Mist background with soft mint glow and
/// optional orbit-ring decoration. Guarantees consistent page chrome.
class EPScaffold extends StatelessWidget {
  final Widget child;
  final bool showOrbits;
  final EdgeInsetsGeometry padding;

  const EPScaffold({
    super.key,
    required this.child,
    this.showOrbits = true,
    this.padding = const EdgeInsets.fromLTRB(
      AppDimensions.lg,
      AppDimensions.md,
      AppDimensions.lg,
      AppDimensions.lg,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          const Positioned.fill(child: _BackgroundGlow()),
          SafeArea(
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );
  }
}

class _BackgroundGlow extends StatelessWidget {
  const _BackgroundGlow();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
      child: const Stack(
        children: [
          Positioned(top: -120, right: -80, child: _Ring(size: 280)),
          Positioned(top: -60, right: -20, child: _Ring(size: 180)),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  final double size;
  const _Ring({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.teal.withOpacity(0.10), width: 1.5),
      ),
    );
  }
}

/// Sticky bottom action bar — primary CTA pinned above the bottom nav.
class EPCtaBar extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const EPCtaBar({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
      AppDimensions.lg,
      AppDimensions.md,
      AppDimensions.lg,
      AppDimensions.md,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.92),
        borderRadius: BorderRadius.circular(AppDimensions.radiusXxl),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: child,
    );
  }
}
