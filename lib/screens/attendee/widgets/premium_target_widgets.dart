import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/app_event.dart';

/// Background used only by the 06–10 redesign. The arcs and mint glow follow
/// the Drive Batch 1 visual reference, not the attached HTML's first screens.
class TargetBackground extends StatelessWidget {
  const TargetBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF2FCFA), Color(0xFFE9FCF6), Color(0xFFD5F9ED)],
          stops: [0, 0.58, 1],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned(
            top: -175,
            right: -155,
            child: IgnorePointer(
              child: SizedBox(
                width: 410,
                height: 410,
                child: CustomPaint(painter: _BackgroundRingsPainter()),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _BackgroundRingsPainter extends CustomPainter {
  const _BackgroundRingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = AppColors.emerald.withOpacity(0.10);
    final center = Offset(size.width / 2, size.height / 2);
    for (final radius in [100.0, 142.0, 184.0]) {
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BackgroundRingsPainter oldDelegate) => false;
}

/// A finite, staggered entrance. The underlying implicit controller is
/// disposed by Flutter; reduced motion renders the final state immediately.
class TargetReveal extends StatelessWidget {
  const TargetReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.fromRight = false,
  });

  final Widget child;
  final int index;
  final bool fromRight;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return child;
    final delayMs = index.clamp(0, 8).toInt() * 70;
    final totalMs = 620 + delayMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      child: child,
      builder: (context, value, child) {
        final progress = ((value * totalMs - delayMs) / 620)
            .clamp(0.0, 1.0)
            .toDouble();
        final eased = Curves.easeOutCubic.transform(progress);
        final distance = 20 * (1 - eased);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: fromRight ? Offset(distance, 0) : Offset(0, distance),
            child: child,
          ),
        );
      },
    );
  }
}

/// A small, decorative 12-second orbit. It stops while the app is inactive,
/// outside TickerMode, or when the platform requests reduced motion.
class TargetOrbit extends StatefulWidget {
  const TargetOrbit({
    super.key,
    required this.icon,
    this.size = 146,
    this.highlighted = false,
  });

  final IconData icon;
  final double size;
  final bool highlighted;

  @override
  State<TargetOrbit> createState() => _TargetOrbitState();
}

class _TargetOrbitState extends State<TargetOrbit>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller;
  bool _reduced = false;
  bool _tickerEnabled = true;
  bool _appActive = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _appActive = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.of(context).disableAnimations;
    _tickerEnabled = TickerMode.of(context);
    _syncAnimation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _syncAnimation();
  }

  void _syncAnimation() {
    if (!_appActive || !_tickerEnabled || _reduced) {
      _controller.stop();
      if (_reduced) _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disc = widget.size * 0.63;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [AppColors.emerald.withOpacity(0.16), Colors.transparent],
            ),
          ),
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) => CustomPaint(
                key: const ValueKey('target-orbit-paint'),
                painter: _OrbitPainter(_controller.value),
                child: child,
              ),
              child: Center(
                child: Container(
                  width: disc,
                  height: disc,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: widget.highlighted
                        ? const LinearGradient(
                            colors: [AppColors.mint, AppColors.aquaMint],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : AppColors.primaryGradient,
                    border: Border.all(
                      color:
                          (widget.highlighted
                                  ? AppColors.emerald
                                  : AppColors.mint)
                              .withOpacity(0.7),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.emerald.withOpacity(0.25),
                        blurRadius: 28,
                        spreadRadius: 3,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.highlighted
                        ? AppColors.deepTeal
                        : AppColors.mint,
                    size: disc * 0.44,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final shortest = size.shortestSide;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.emerald.withOpacity(0.25);
    canvas.drawCircle(center, shortest * 0.40, ring);
    ring.color = AppColors.emerald.withOpacity(0.13);
    canvas.drawCircle(center, shortest * 0.49, ring);
    final angle = phase * 2 * math.pi - math.pi / 2;
    final point =
        center + Offset(math.cos(angle), math.sin(angle)) * shortest * 0.40;
    canvas.drawCircle(point, 3.4, Paint()..color = AppColors.emerald);
    canvas.drawCircle(
      center + Offset(-shortest * 0.40, shortest * 0.18),
      2.5,
      Paint()..color = AppColors.teal.withOpacity(0.45),
    );
    final sparkle = center + Offset(shortest * 0.39, -shortest * 0.23);
    final star = Path()
      ..moveTo(sparkle.dx, sparkle.dy - 5)
      ..quadraticBezierTo(
        sparkle.dx + 1,
        sparkle.dy - 1,
        sparkle.dx + 5,
        sparkle.dy,
      )
      ..quadraticBezierTo(
        sparkle.dx + 1,
        sparkle.dy + 1,
        sparkle.dx,
        sparkle.dy + 5,
      )
      ..quadraticBezierTo(
        sparkle.dx - 1,
        sparkle.dy + 1,
        sparkle.dx - 5,
        sparkle.dy,
      )
      ..quadraticBezierTo(
        sparkle.dx - 1,
        sparkle.dy - 1,
        sparkle.dx,
        sparkle.dy - 5,
      )
      ..close();
    canvas.drawPath(star, Paint()..color = AppColors.emerald.withOpacity(0.65));
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) =>
      phase != oldDelegate.phase;
}

class TargetHeader extends StatelessWidget {
  const TargetHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Material(
          color: Colors.white.withOpacity(0.86),
          borderRadius: BorderRadius.circular(17),
          child: InkWell(
            borderRadius: BorderRadius.circular(17),
            onTap: onBack,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: AppColors.paleMint),
              ),
              child: const Tooltip(
                message: 'Back',
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.deepTeal,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.h1),
              if (subtitle != null)
                Text(subtitle!, style: AppTextStyles.caption),
            ],
          ),
        ),
      ],
    );
  }
}

/// Reusable Drive-inspired event summary for the review and registered states.
class TargetEventSummary extends StatelessWidget {
  const TargetEventSummary({super.key, required this.event, this.statusLabel});

  final AppEvent event;
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    final date = event.date;
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.featuredGradient,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppColors.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              right: -45,
              top: -65,
              child: IgnorePointer(
                child: SizedBox(
                  width: 190,
                  height: 190,
                  child: CustomPaint(painter: _CardRingsPainter()),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (statusLabel != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.mint,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              statusLabel!,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.abyss,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Text(
                          event.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.h2.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${event.venue} · ${Formatters.time(event.startTime)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.paleMint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Container(
                    width: 64,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withOpacity(0.32)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${date.day}',
                          style: AppTextStyles.h1.copyWith(
                            color: Colors.white,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          Formatters.monthShort(date).toUpperCase(),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.paleMint,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardRingsPainter extends CustomPainter {
  const _CardRingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.paleMint.withOpacity(0.20);
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, size.width * 0.32, paint);
    canvas.drawCircle(center, size.width * 0.47, paint);
  }

  @override
  bool shouldRepaint(covariant _CardRingsPainter oldDelegate) => false;
}
