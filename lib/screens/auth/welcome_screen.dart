import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../routing/app_routes.dart';
import '../../widgets/ep/ep.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: SingleChildScrollView(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 32),
          Stack(alignment: Alignment.center, children: [
            const EPOrbitRings(size: 240),
            Container(width: 92, height: 92,
              decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(24), boxShadow: AppColors.cardShadow),
              child: const Icon(Icons.event_available_rounded, size: 48, color: AppColors.teal)),
          ]),
          const SizedBox(height: 12),
          Text('EventPulse', textAlign: TextAlign.center, style: AppTextStyles.display.copyWith(color: AppColors.abyss)),
          const SizedBox(height: 8),
          Text('DISCOVER · PLAN · ATTEND', textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(letterSpacing: 2, color: AppColors.deepTeal)),
          const SizedBox(height: 32),
          Text('One app for every role. After you sign in, you will see the tools that match your account.',
            textAlign: TextAlign.center, style: AppTextStyles.bodyMedium),
          const SizedBox(height: 32),
          EPPrimaryButton(label: 'Sign in', trailingIcon: Icons.arrow_forward_rounded, onPressed: () => context.go(AppRoutes.login)),
          const SizedBox(height: 10),
          EPOutlineButton(label: 'Create attendee account', onPressed: () => context.go(AppRoutes.register)),
          const SizedBox(height: 8),
          TextButton(onPressed: () => context.go('${AppRoutes.register}?role=organizer'), child: const Text('Create organizer account')),
        ]),
      )),
    ))),
  );
}
