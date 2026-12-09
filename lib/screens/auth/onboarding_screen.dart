import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/onboarding_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../routing/app_routes.dart';
import '../../widgets/ep/ep.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;
  bool _saving = false;

  static const _slides = [
    (Icons.calendar_month_outlined, 'Discover events around you', 'Browse upcoming events and find the ones that match what you care about.'),
    (Icons.confirmation_number_outlined, 'Register in a few taps', 'Review your details and register for free events.'),
    (Icons.shield_outlined, 'Show your ticket at the door', 'Your QR ticket lives in the app. An assigned volunteer scans it when you arrive.'),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish(String destination) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await OnboardingService().complete();
      if (mounted) context.go(destination);
    } catch (_) {
      if (mounted) context.showError('Could not save your preference. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    SizedBox(width: 36, height: 36, child: CircularProgressIndicator(
                      value: (_index + 1) / _slides.length,
                      color: AppColors.teal, backgroundColor: AppColors.paleMint, strokeWidth: 3,
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Step ${_index + 1} of ${_slides.length}', style: AppTextStyles.label)),
                    TextButton(onPressed: _saving ? null : () => _finish(AppRoutes.welcome), child: const Text('Skip')),
                  ]),
                  const SizedBox(height: 16),
                  Expanded(
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: _slides.length,
                      onPageChanged: (value) => setState(() => _index = value),
                      itemBuilder: (context, index) {
                        final slide = _slides[index];
                        return SingleChildScrollView(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            EPDarkCard(child: SizedBox(
                              height: 260,
                              child: Stack(alignment: Alignment.center, children: [
                                const EPOrbitRings(size: 220, color: AppColors.paleMint),
                                Container(
                                  width: 78, height: 78,
                                  decoration: BoxDecoration(color: AppColors.glassDark, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.glassBorderDark)),
                                  child: Icon(slide.$1, size: 38, color: AppColors.white),
                                ),
                              ]),
                            )),
                            const SizedBox(height: 24),
                            Text(slide.$2, style: AppTextStyles.h1),
                            const SizedBox(height: 12),
                            Text(slide.$3, style: AppTextStyles.bodyMedium),
                          ],
                        ));
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  EPPrimaryButton(
                    label: _index == _slides.length - 1 ? 'Get started' : 'Continue',
                    trailingIcon: Icons.arrow_forward_rounded,
                    isLoading: _saving,
                    onPressed: () {
                      if (_index == _slides.length - 1) {
                        _finish(AppRoutes.welcome);
                      } else {
                        _pages.animateToPage(_index + 1,
                          duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 250),
                          curve: Curves.easeOut);
                      }
                    },
                  ),
                  TextButton(onPressed: _saving ? null : () => _finish(AppRoutes.login), child: const Text('Already have an account? Sign in')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
