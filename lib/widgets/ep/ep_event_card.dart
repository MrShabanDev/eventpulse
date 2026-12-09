import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_event.dart';
import '../../models/enums.dart';
import 'ep_card.dart';
import 'ep_chip.dart';

/// A compact real-data event row used in discovery and management lists.
class EPEventCard extends StatelessWidget {
  const EPEventCard({super.key, required this.event, this.onTap, this.status});
  final AppEvent event;
  final VoidCallback? onTap;
  final Widget? status;

  @override
  Widget build(BuildContext context) {
    return EPCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppDimensions.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EPDateTile(date: event.date),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(event.title, style: AppTextStyles.title),
                if (event.categoryName != null &&
                    event.categoryName!.isNotEmpty)
                  Text(event.categoryName!, style: AppTextStyles.caption),
                const SizedBox(height: 4),
                _MetaLine(icon: Icons.location_on_outlined, text: event.venue),
                _MetaLine(
                  icon: Icons.schedule_rounded,
                  text: Formatters.time(event.startTime),
                ),
                const SizedBox(height: 4),
                Text(
                  Formatters.seatsLeftLabel(
                    capacity: event.capacity,
                    taken: event.registrationCount,
                  ),
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (event.status == EventStatus.rejected && event.rejectionReason != null) ...[
                  const SizedBox(height: 4),
                  Text(event.rejectionReason!, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Flexible(
            child:
                status ??
                (event.isFull ? EPPill.full('Full') : EPPill.neutral('Free')),
          ),
        ],
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppColors.teal),
        const SizedBox(width: 4),
        Expanded(child: Text(text, style: AppTextStyles.caption)),
      ],
    ),
  );
}

class EPDateTile extends StatelessWidget {
  const EPDateTile({super.key, required this.date, this.size = 56});
  final DateTime date;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minWidth: size, minHeight: size),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.deepTeal,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${date.day}',
            style: AppTextStyles.h2.copyWith(color: AppColors.white),
          ),
          Text(
            Formatters.monthShort(date).toUpperCase(),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.mint,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Batch 1 featured event, driven exclusively by the returned event data.
class EPFeaturedCard extends StatefulWidget {
  const EPFeaturedCard({super.key, required this.event, this.onTap});
  final AppEvent event;
  final VoidCallback? onTap;

  @override
  State<EPFeaturedCard> createState() => _EPFeaturedCardState();
}

class _EPFeaturedCardState extends State<EPFeaturedCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final progress = event.capacity <= 0
        ? 0.0
        : (event.registrationCount / event.capacity).clamp(0.0, 1.0).toDouble();
    final left = event.seatsLeft.clamp(
      0,
      event.capacity > 0 ? event.capacity : 0,
    );
    final reducedMotion = MediaQuery.of(context).disableAnimations;
    return EPDarkCard(
      onTap: widget.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EPPill(
                      label: event.isFull ? 'Event full' : 'Free event',
                      icon: Icons.circle,
                      background: AppColors.glassDark,
                      foreground: AppColors.paleMint,
                      outlined: true,
                    ),
                    const SizedBox(height: AppDimensions.md),
                    Text(
                      event.title,
                      style: AppTextStyles.h1.copyWith(color: AppColors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              EPDateTile(date: event.date, size: 64),
            ],
          ),
          const SizedBox(height: AppDimensions.md),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _LightMeta(icon: Icons.location_on_outlined, text: event.venue),
              _LightMeta(
                icon: Icons.schedule_rounded,
                text: Formatters.time(event.startTime),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.md),
          EPPill(
            label: Formatters.countdown(event.startTime),
            icon: Icons.schedule_rounded,
            background: AppColors.glassDark,
            foreground: AppColors.paleMint,
            outlined: true,
          ),
          const SizedBox(height: AppDimensions.lg),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: reducedMotion ? progress : 0, end: progress),
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 700),
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 6,
                backgroundColor: AppColors.glassDark,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.mint),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${event.registrationCount} registered',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.paleMint,
                  ),
                ),
              ),
              Text(
                '$left seats left',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.paleMint,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LightMeta extends StatelessWidget {
  const _LightMeta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: AppColors.paleMint),
      const SizedBox(width: 5),
      Flexible(child: Text(text, style: AppTextStyles.onBrandSmall)),
    ],
  );
}
