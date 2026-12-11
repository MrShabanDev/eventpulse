import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/services/calendar_service.dart';
import '../../core/services/share_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/result.dart';
import '../../models/app_event.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/poster_image.dart';
import '../../widgets/ep/ep.dart';
import 'widgets/premium_target_widgets.dart';
import 'widgets/target_navigation.dart';

/// Screen 08, shown for an upcoming, approved event with no seats remaining.
/// The server remains responsible for enforcing capacity at registration.
class EventFullScreen extends StatelessWidget {
  const EventFullScreen({super.key, required this.event});

  final AppEvent event;

  Future<void> _share(BuildContext context) async {
    try {
      await ShareService().shareEventLink(event, AppConfig.eventLink(event.id));
    } catch (error) {
      if (context.mounted) context.showError(ErrorMessages.friendly(error));
    }
  }

  Future<void> _calendar(BuildContext context) async {
    try {
      final added = await CalendarService().addEvent(event);
      if (!context.mounted) return;
      if (added) {
        context.showInfo('Calendar action completed.');
      } else {
        context.showError('Could not open the calendar.');
      }
    } catch (error) {
      if (context.mounted) context.showError(ErrorMessages.friendly(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = event.capacity <= 0
        ? 0.0
        : (event.registrationCount / event.capacity).clamp(0.0, 1.0).toDouble();
    final remaining = event.seatsLeft.clamp(
      0,
      event.capacity > 0 ? event.capacity : 0,
    );
    final organizer = event.organizerName?.trim().isNotEmpty == true
        ? event.organizerName!
        : 'Organizer';
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      backgroundColor: AppColors.mist,
      body: TargetBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ColoredBox(
              color: AppColors.white,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        _FullHero(
                          event: event,
                          onBack: () => targetBack(context, AppRoutes.home),
                          onShare: () => _share(context),
                          onCalendar: () => _calendar(context),
                          onReport: () =>
                              context.push(AppRoutes.reportEventPath(event.id)),
                        ),
                        Transform.translate(
                          offset: const Offset(0, -24),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                            decoration: const BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(30),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TargetReveal(
                                  index: 1,
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      EPPill.full('Full'),
                                      EPPill.neutral('Free entry'),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TargetReveal(
                                  index: 2,
                                  child: Text(
                                    event.title,
                                    style: AppTextStyles.h1,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                TargetReveal(
                                  index: 3,
                                  child: EPDarkCard(
                                    padding: const EdgeInsets.all(18),
                                    child: Row(
                                      children: [
                                        SizedBox.square(
                                          dimension: 62,
                                          child: TweenAnimationBuilder<double>(
                                            tween: Tween(
                                              begin: reduceMotion
                                                  ? progress
                                                  : 0,
                                              end: progress,
                                            ),
                                            duration: reduceMotion
                                                ? Duration.zero
                                                : const Duration(
                                                    milliseconds: 1700,
                                                  ),
                                            curve: Curves.easeOutCubic,
                                            builder: (context, value, child) =>
                                                Stack(
                                                  alignment: Alignment.center,
                                                  children: [
                                                    SizedBox.expand(
                                                      child:
                                                          CircularProgressIndicator(
                                                            value: value,
                                                            strokeWidth: 6,
                                                            backgroundColor:
                                                                Colors.white
                                                                    .withOpacity(
                                                                      0.18,
                                                                    ),
                                                            color:
                                                                AppColors.mint,
                                                          ),
                                                    ),
                                                    child!,
                                                  ],
                                                ),
                                            child: Text(
                                              '${(progress * 100).round()}%',
                                              style: AppTextStyles.label
                                                  .copyWith(
                                                    color: AppColors.white,
                                                  ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '$remaining spots left',
                                                style: AppTextStyles.h2
                                                    .copyWith(
                                                      color: AppColors.white,
                                                    ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '${event.registrationCount} of ${event.capacity} registered',
                                                style: AppTextStyles.caption
                                                    .copyWith(
                                                      color: AppColors.paleMint,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TargetReveal(
                                  index: 4,
                                  child: EPCard(
                                    color: AppColors.accentSoft,
                                    elevated: false,
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          Icons.info_outline_rounded,
                                          color: AppColors.teal,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Registration is closed',
                                                style: AppTextStyles.title,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'All seats are taken. New registrations stop when the event is full.',
                                                style: AppTextStyles.bodyMedium,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TargetReveal(
                                  index: 5,
                                  child: EPCard(
                                    color: AppColors.mist,
                                    elevated: false,
                                    child: Row(
                                      children: [
                                        EPAvatar(name: organizer),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                organizer,
                                                style: AppTextStyles.title,
                                              ),
                                              Text(
                                                'Event organizer',
                                                style: AppTextStyles.caption,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // Keep the full-state summary uncluttered on
                                // the initial viewport; the original event
                                // details remain available by scrolling.
                                const SizedBox(height: 80),
                                TargetReveal(
                                  index: 6,
                                  child: _FullEventDetails(
                                    event: event,
                                    onCalendar: () => _calendar(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 696),
            child: EPCtaBar(
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Entry', style: AppTextStyles.caption),
                      Text('Free', style: AppTextStyles.h2),
                    ],
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: EPPrimaryButton(
                      label: 'Registration closed',
                      onPressed: null,
                      disabledBackgroundColor: AppColors.surfaceMuted,
                      disabledForegroundColor: AppColors.deepTeal,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Preserve the ordinary event details below the full-capacity summary.
class _FullEventDetails extends StatelessWidget {
  const _FullEventDetails({required this.event, required this.onCalendar});

  final AppEvent event;
  final VoidCallback onCalendar;

  @override
  Widget build(BuildContext context) {
    Widget detail(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.label),
          const SizedBox(height: 2),
          Text(value, style: AppTextStyles.bodyMedium),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('About this event', style: AppTextStyles.h2),
        if (event.description.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(event.description, style: AppTextStyles.body),
        ],
        detail('Date', Formatters.date(event.date)),
        detail(
          'Time',
          '${Formatters.time(event.startTime)} – ${Formatters.time(event.endTime)}',
        ),
        detail('Venue', event.venue),
        if (event.categoryName?.trim().isNotEmpty == true)
          detail('Category', event.categoryName!),
        if (event.contactEmail?.trim().isNotEmpty == true)
          detail('Contact email', event.contactEmail!),
        if (event.contactPhone?.trim().isNotEmpty == true)
          detail('Contact phone', event.contactPhone!),
        const SizedBox(height: 24),
        EPOutlineButton(
          label: 'Add to calendar',
          icon: Icons.calendar_month_outlined,
          onPressed: onCalendar,
        ),
      ],
    );
  }
}

class _FullHero extends StatelessWidget {
  const _FullHero({
    required this.event,
    required this.onBack,
    required this.onShare,
    required this.onCalendar,
    required this.onReport,
  });

  final AppEvent event;
  final VoidCallback onBack;
  final VoidCallback onShare;
  final VoidCallback onCalendar;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 250 + MediaQuery.of(context).padding.top,
      decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (event.posterUrl?.trim().isNotEmpty == true) ...[
            PosterImage(
              url: event.posterUrl,
              height: 250 + MediaQuery.of(context).padding.top,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.deepTeal.withOpacity(0.55),
                    AppColors.abyss.withOpacity(0.84),
                  ],
                ),
              ),
            ),
          ],
          const IgnorePointer(child: CustomPaint(painter: _CrowdPainter())),
          Center(
            child: TargetReveal(
              index: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: Colors.white.withOpacity(0.30)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${event.date.day}',
                          style: AppTextStyles.display.copyWith(
                            color: Colors.white,
                            fontSize: 50,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${Formatters.monthShort(event.date).toUpperCase()} · ${Formatters.weekdayShort(event.date).toUpperCase()}',
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.paleMint,
                            letterSpacing: 1.5,
                          ),
                        ),
                        Text(
                          Formatters.time(event.startTime),
                          style: AppTextStyles.onBrandSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            child: _HeroIcon(
              tooltip: 'Back',
              icon: Icons.arrow_back_rounded,
              onPressed: onBack,
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            right: 16,
            child: Row(
              children: [
                _HeroIcon(
                  tooltip: 'Share event',
                  icon: Icons.ios_share_rounded,
                  onPressed: onShare,
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  tooltip: 'More event actions',
                  color: Colors.white,
                  iconColor: Colors.white,
                  onSelected: (value) {
                    if (value == 'calendar') onCalendar();
                    if (value == 'report') onReport();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'calendar',
                      child: Text('Add to calendar'),
                    ),
                    PopupMenuItem(
                      value: 'report',
                      child: Text('Report this event'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroIcon extends StatelessWidget {
  const _HeroIcon({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.deepTeal.withOpacity(0.7),
      borderRadius: BorderRadius.circular(16),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _CrowdPainter extends CustomPainter {
  const _CrowdPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.paleMint.withOpacity(0.12);
    final center = Offset(size.width / 2, size.height * 0.42);
    canvas.drawCircle(center, 118, ring);
    canvas.drawCircle(center, 160, ring);
    for (var i = 0; i < 8; i++) {
      final x = size.width * (0.04 + i * 0.13);
      final y = size.height * (0.76 + (i.isEven ? 0 : 0.025));
      final color = (i % 3 == 0 ? AppColors.aquaMint : AppColors.emerald)
          .withOpacity(i.isEven ? 0.65 : 0.42);
      final body = Paint()..color = color;
      final arms = Paint()
        ..color = color
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round;
      canvas.drawCircle(Offset(x, y), 8, body);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 12, y + 13, 24, size.height * 0.28),
          const Radius.circular(8),
        ),
        body,
      );
      canvas.drawLine(Offset(x - 9, y + 24), Offset(x - 22, y + 3), arms);
      canvas.drawLine(Offset(x + 9, y + 24), Offset(x + 22, y + 2), arms);
    }
  }

  @override
  bool shouldRepaint(covariant _CrowdPainter oldDelegate) => false;
}
