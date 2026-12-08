import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Poster image with graceful fallback (FR-EVT-03).
class PosterImage extends StatelessWidget {
  const PosterImage({
    super.key,
    required this.url,
    this.height = 220,
  });

  final String? url;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return Container(
        height: height,
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: const Center(
          child: Icon(Icons.event_rounded, size: 64, color: Colors.white70),
        ),
      );
    }
    return CachedNetworkImage(
      imageUrl: url!,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      placeholder: (_, __) => Container(
        height: height,
        color: AppColors.surfaceMuted,
        child: const Center(child: CircularProgressIndicator()),
      ),
      errorWidget: (_, __, ___) => Container(
        height: height,
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: const Center(
          child: Icon(Icons.event_rounded, size: 64, color: Colors.white70),
        ),
      ),
    );
  }
}
