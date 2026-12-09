import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/ep/ep.dart';

/// Shared, real-profile view. Role tools and event assignments remain reachable
/// from here without changing the four shared dock destinations.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                EPDarkCard(
                  child: Column(children: [
                    EPHeader(
                      title: 'Profile', dark: true,
                      trailing: EPActionButton(
                        icon: Icons.edit_outlined, label: 'Edit profile', dark: true,
                        onTap: () => context.push(AppRoutes.editProfile),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.paleMint, width: 3)),
                      child: AvatarWidget(name: user?.fullName ?? '?', imageUrl: user?.avatarUrl, radius: 43),
                    ),
                    const SizedBox(height: 16),
                    Text(user?.fullName ?? '—', style: AppTextStyles.h2.copyWith(color: AppColors.white), textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    EPPill(label: user?.role.label ?? 'Attendee', icon: Icons.check_rounded,
                      background: AppColors.mint, foreground: AppColors.abyss),
                  ]),
                ),
                const SizedBox(height: 20),
                EPListTile(icon: Icons.mail_outline_rounded, title: user?.email ?? '—', subtitle: 'Email'),
                const SizedBox(height: 10),
                EPListTile(icon: Icons.phone_outlined, title: user?.phone ?? '—', subtitle: 'Phone'),
                if ((user?.university?.isNotEmpty ?? false) || (user?.department?.isNotEmpty ?? false)) ...[
                  const SizedBox(height: 10),
                  EPListTile(icon: Icons.school_outlined, title: user?.university ?? 'University', subtitle: user?.department),
                ],
                if (user?.organizationName?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 10),
                  EPListTile(icon: Icons.business_outlined, title: user!.organizationName!, subtitle: 'Organization'),
                ],
                const SizedBox(height: 16),
                EPPrimaryButton(label: 'Edit profile', icon: Icons.edit_outlined, onPressed: () => context.push(AppRoutes.editProfile)),
                const SizedBox(height: 24),
                Text('YOUR TOOLS', style: AppTextStyles.label.copyWith(letterSpacing: 1.2, color: AppColors.deepTeal)),
                const SizedBox(height: 10),
                if (user != null && user.role != UserRole.attendee) ...[
                  EPListTile(
                    icon: switch (user.role) {
                      UserRole.organizer => Icons.event_outlined,
                      UserRole.volunteer => Icons.qr_code_scanner_rounded,
                      UserRole.admin => Icons.admin_panel_settings_outlined,
                      UserRole.attendee => Icons.home_outlined,
                    },
                    title: switch (user.role) {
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
                  const SizedBox(height: 10),
                ],
                if (user != null && user.role != UserRole.volunteer) ...[
                  EPListTile(icon: Icons.qr_code_scanner_rounded, title: 'Assigned events', onTap: () {
                    ref.read(bottomNavIndexProvider.notifier).state = -2;
                    context.go(AppRoutes.home);
                  }),
                  const SizedBox(height: 10),
                ],
                EPListTile(icon: Icons.settings_outlined, title: 'Settings', onTap: () => context.push(AppRoutes.settings)),
                const SizedBox(height: 10),
                EPListTile(icon: Icons.help_outline_rounded, title: 'Help & support', onTap: () => context.push(AppRoutes.help)),
                const SizedBox(height: 10),
                EPListTile(icon: Icons.delete_outline_rounded, title: 'Request account deletion', onTap: () => context.push(AppRoutes.accountDeletion)),
                const SizedBox(height: 16),
                EPOutlineButton(label: 'Sign out', icon: Icons.logout_rounded, onPressed: () async {
                  final confirmed = await AppDialogs.confirm(
                    context: context, title: 'Sign out?',
                    message: 'You will need to sign in again to continue.', confirmLabel: 'Sign out',
                  );
                  if (!confirmed || !context.mounted) return;
                  try {
                    final auth = ref.read(authProvider.notifier);
                    final nav = ref.read(bottomNavIndexProvider.notifier);
                    await auth.signOut();
                    nav.state = -1;
                    if (context.mounted) context.go(AppRoutes.login);
                  } catch (e) {
                    if (context.mounted) context.showError(ErrorMessages.friendly(e));
                  }
                }),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
