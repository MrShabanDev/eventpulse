import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/services/onboarding_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_dimensions.dart';
import '../core/theme/app_text_styles.dart';
import '../providers/auth_provider.dart';
import '../routing/app_routes.dart';

/// Splash: restores the session, then routes to home or login.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    if (!AppConfig.isSupabaseConfigured) {
      if (mounted) context.go(AppRoutes.setupRequired);
      return;
    }
    await ref.read(authProvider.notifier).restoreSession();
    if (!mounted) return;
    final authed = ref.read(authProvider).isAuthenticated;
    if (authed) {
      context.go(AppRoutes.home);
      return;
    }
    try {
      final seen = await OnboardingService().hasSeenOnboarding();
      if (mounted) context.go(seen ? AppRoutes.welcome : AppRoutes.onboarding);
    } catch (_) {
      // If local preferences are unavailable, let the user sign in normally.
      if (mounted) context.go(AppRoutes.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  size: 56,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: AppDimensions.xl),
              Text(
                AppConfig.appName,
                style: AppTextStyles.displayLarge.copyWith(color: Colors.white),
              ),
              const SizedBox(height: AppDimensions.sm),
              Text(
                'Discover. Register. Attend.',
                style: AppTextStyles.onBrandSmall,
              ),
              const SizedBox(height: AppDimensions.xxxl),
              const CircularProgressIndicator(color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
