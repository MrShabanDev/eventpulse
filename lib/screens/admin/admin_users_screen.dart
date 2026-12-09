import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/app_search_bar.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// User search + account status management (FR-ADM-03, FR-ACC-09).
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _search = TextEditingController();
  String _query = '';
  int _refresh = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _toggleSuspend(String userId, bool suspend) async {
    final confirmed = await AppDialogs.confirm(
      context: context,
      title: suspend ? 'Suspend account?' : 'Reactivate account?',
      message: suspend
          ? 'This user will be blocked from protected functions.'
          : 'This user will regain access to protected functions.',
      confirmLabel: suspend ? 'Suspend' : 'Reactivate',
      destructive: suspend,
    );
    if (!confirmed) return;
    try {
      await ref.read(authRepositoryProvider).setAccountStatus(
            userId,
            suspend ? AccountStatus.suspended : AccountStatus.active,
          );
      setState(() => _refresh++);
      if (mounted) {
        context.showSuccess(
          suspend ? 'Account suspended.' : 'Account reactivated.',
        );
      }
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: AppSearchBar(
              controller: _search,
              hint: 'Search by name or email…',
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: FutureBuilder(
              key: ValueKey('$_query-$_refresh'),
              future: _query.trim().isEmpty
                  ? ref.read(authRepositoryProvider).listUsers()
                  : ref.read(authRepositoryProvider).searchUsers(_query.trim()),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingState(message: 'Loading users…');
                }
                if (snapshot.hasError) {
                  return ErrorState(
                    message: ErrorMessages.friendly(snapshot.error!),
                  );
                }
                final users = snapshot.data ?? [];
                if (users.isEmpty) {
                  return const EmptyState(
                    title: 'No users found',
                    icon: Icons.people_outline_rounded,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppDimensions.lg),
                  itemCount: users.length,
                  separatorBuilder: (_, __) =>
                      const VSpace(AppDimensions.md),
                  itemBuilder: (context, i) {
                    final user = users[i];
                    final suspended = user.isSuspended;
                    return AppCard(
                      child: Row(
                        children: [
                          AvatarWidget(name: user.fullName),
                          const HSpace(AppDimensions.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(user.fullName, style: AppTextStyles.title),
                                Text(user.email, style: AppTextStyles.bodySmall),
                                const SizedBox(height: 2),
                                Text(
                                  '${user.role.label} · '
                                  '${switch (user.status) {
                                    AccountStatus.active => 'Active',
                                    AccountStatus.suspended => 'Suspended',
                                    AccountStatus.deletionRequested => 'Deletion requested',
                                    AccountStatus.deleted => 'Deleted',
                                  }}',
                                  style: AppTextStyles.caption.copyWith(
                                    color: suspended
                                        ? AppColors.error
                                        : AppColors.success,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (user.role != UserRole.admin &&
                              (user.status == AccountStatus.active || user.status == AccountStatus.suspended))
                            AppButton(
                              label: suspended ? 'Reactivate' : 'Suspend',
                              variant: suspended
                                  ? AppButtonVariant.secondary
                                  : AppButtonVariant.outline,
                              onPressed: () =>
                                  _toggleSuspend(user.id, !suspended),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
