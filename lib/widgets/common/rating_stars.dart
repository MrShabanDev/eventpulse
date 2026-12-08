import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';

/// Interactive 1–5 star rating (FR-FBK-01).
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    required this.onChanged,
  });

  final int rating;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final star = index + 1;
        final filled = star <= rating;
        return IconButton(
          icon: Icon(
            filled ? Icons.star_rounded : Icons.star_border_rounded,
            color: filled ? AppColors.accent : AppColors.textHint,
            size: 36,
          ),
          onPressed: () => onChanged(star),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(
            minWidth: AppDimensions.touchTarget,
            minHeight: AppDimensions.touchTarget,
          ),
        );
      }),
    );
  }
}

/// Read-only average rating display.
class RatingDisplay extends StatelessWidget {
  const RatingDisplay({super.key, required this.average, required this.count});

  final double average;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, color: AppColors.accent, size: 18),
        const SizedBox(width: 4),
        Text(
          average.toStringAsFixed(1),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 4),
        Text('($count)'),
      ],
    );
  }
}
