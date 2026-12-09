import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/services/poster_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

/// Private event poster with an expiring signed URL and an honest error state.
class PosterImage extends StatefulWidget {
  const PosterImage({super.key, required this.url, this.height = 220});
  final String? url;
  final double height;

  @override
  State<PosterImage> createState() => _PosterImageState();
}

class _PosterImageState extends State<PosterImage> {
  Future<String>? _imageUrl;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant PosterImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) _resolve();
  }

  void _resolve() {
    final value = widget.url;
    if (value == null || value.isEmpty) {
      _imageUrl = null;
      return;
    }
    final path = PosterService.objectPath(value);
    _imageUrl = path == null ? Future.value(value) : PosterService().signedUrl(path);
  }

  Widget _fallback({bool failed = false}) => Container(
    height: widget.height,
    width: double.infinity,
    decoration: const BoxDecoration(gradient: AppColors.heroGradient),
    child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.event_rounded, size: 48, color: Colors.white70),
      if (failed) Text('Poster unavailable', style: AppTextStyles.onBrandSmall),
    ])),
  );

  @override
  Widget build(BuildContext context) {
    final imageUrl = _imageUrl;
    if (imageUrl == null) return _fallback();
    return FutureBuilder<String>(
      future: imageUrl,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _fallback(failed: true);
        if (!snapshot.hasData) {
          return Container(
            height: widget.height,
            color: AppColors.surfaceMuted,
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        return CachedNetworkImage(
          imageUrl: snapshot.data!,
          height: widget.height,
          width: double.infinity,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(
            height: widget.height,
            color: AppColors.surfaceMuted,
            child: const Center(child: CircularProgressIndicator()),
          ),
          errorWidget: (_, __, ___) => _fallback(failed: true),
        );
      },
    );
  }
}
