import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_event.dart';
import 'status_badge.dart';

/// Event list card used in discovery, organizer lists and admin queues.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.showStatus = false,
  });

  final AppEvent event;
  final VoidCallback onTap;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppDimensions.radiusLg),
                ),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: event.posterUrl != null
                      ? CachedNetworkImage(
                          imageUrl: event.posterUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: AppColors.surfaceMuted,
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                          errorWidget: (_, __, ___) => _placeholder(),
                        )
                      : _placeholder(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (event.categoryName != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusFull,
                              ),
                            ),
                            child: Text(
                              event.categoryName!,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        const Spacer(),
                        if (showStatus) StatusBadge(status: event.status),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      event.title,
                      style: AppTextStyles.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    _meta(Icons.calendar_today_rounded,
                        Formatters.dateRange(event.startTime, event.endTime)),
                    const SizedBox(height: 2),
                    _meta(Icons.location_on_outlined, event.venue),
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      children: [
                        Icon(
                          event.isFull
                              ? Icons.event_busy_rounded
                              : Icons.event_available_rounded,
                          size: 16,
                          color: event.isFull
                              ? AppColors.error
                              : AppColors.success,
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        Text(
                          Formatters.seatsLeftLabel(
                            capacity: event.capacity,
                            taken: event.registrationCount,
                          ),
                          style: AppTextStyles.caption.copyWith(
                            color: event.isFull
                                ? AppColors.error
                                : AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.brandGradient),
      child: const Center(
        child: Icon(Icons.event_rounded, size: 48, color: Colors.white70),
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: AppDimensions.xs),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
