import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/section_header.dart';

/// Profile (FR-ACC-06). Shared across all roles.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const VSpace(AppDimensions.lg),
              Center(
                child: AvatarWidget(
                  name: user?.fullName ?? '?',
                  imageUrl: user?.avatarUrl,
                  radius: 44,
                ),
              ),
              const VSpace(AppDimensions.md),
              Text(
                user?.fullName ?? '—',
                style: AppTextStyles.displayMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                user?.email ?? '',
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const VSpace(AppDimensions.sm),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.md,
                    vertical: AppDimensions.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusFull,
                    ),
                  ),
                  child: Text(
                    user?.role.label ?? 'Attendee',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const VSpace(AppDimensions.xxl),
              if (user != null && user.role != UserRole.attendee)
                _menuItem(
                  context,
                  icon: switch (user.role) {
                    UserRole.organizer => Icons.event_outlined,
                    UserRole.volunteer => Icons.qr_code_scanner_rounded,
                    UserRole.admin => Icons.admin_panel_settings_outlined,
                    UserRole.attendee => Icons.home_outlined,
                  },
                  label: switch (user.role) {
                    UserRole.organizer => 'My events',
                    UserRole.volunteer => 'Assigned events',
                    UserRole.admin => 'Admin dashboard',
                    UserRole.attendee => 'Home',
                  },
                  onTap: () {
                    ref.read(bottomNavIndexProvider.notifier).state = -1;
                    context.go(AppRoutes.home);
                  },
                ),
              if (user != null && user.role != UserRole.volunteer)
                _menuItem(
                  context,
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'Assigned events',
                  onTap: () {
                    ref.read(bottomNavIndexProvider.notifier).state = -2;
                    context.go(AppRoutes.home);
                  },
                ),
              _menuItem(
                context,
                icon: Icons.edit_rounded,
                label: 'Edit profile',
                onTap: () => context.push(AppRoutes.editProfile),
              ),
              _menuItem(
                context,
                icon: Icons.settings_rounded,
                label: 'Settings',
                onTap: () => context.push(AppRoutes.settings),
              ),
              _menuItem(
                context,
                icon: Icons.help_outline_rounded,
                label: 'Help & support',
                onTap: () => context.push(AppRoutes.help),
              ),
              _menuItem(
                context,
                icon: Icons.delete_outline_rounded,
                label: 'Request account deletion',
                onTap: () => context.push(AppRoutes.accountDeletion),
              ),
              const VSpace(AppDimensions.lg),
              AppButton(
                label: 'Sign out',
                icon: Icons.logout_rounded,
                variant: AppButtonVariant.outline,
                onPressed: () async {
                  final confirmed = await AppDialogs.confirm(
                    context: context,
                    title: 'Sign out?',
                    message: 'You will need to sign in again to continue.',
                    confirmLabel: 'Sign out',
                  );
                  if (!confirmed) return;
                  try {
                    await ref.read(authProvider.notifier).signOut();
                    ref.read(bottomNavIndexProvider.notifier).state = -1;
                    if (context.mounted) context.go(AppRoutes.login);
                  } catch (e) {
                    if (context.mounted) context.showError(ErrorMessages.friendly(e));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.md),
      child: AppCard(
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const HSpace(AppDimensions.md),
            Expanded(child: Text(label, style: AppTextStyles.bodyLarge)),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
