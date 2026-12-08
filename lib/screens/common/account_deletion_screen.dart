import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/section_header.dart';

/// Account deletion request (FR-ACC-07, NFR-PRV-04).
/// Flags the account; final data handling follows the retention policy
/// (OD-09) via admin/Edge Function processing.
class AccountDeletionScreen extends ConsumerStatefulWidget {
  const AccountDeletionScreen({super.key});

  @override
  ConsumerState<AccountDeletionScreen> createState() =>
      _AccountDeletionScreenState();
}

class _AccountDeletionScreenState
    extends ConsumerState<AccountDeletionScreen> {
  bool _submitting = false;

  Future<void> _request() async {
    final confirmed = await AppDialogs.confirm(
      context: context,
      title: 'Request account deletion?',
      message:
          'Your account will be flagged for deletion and you will be '
          'signed out. Records required for reporting may be retained '
          'per the retention policy.',
      confirmLabel: 'Request deletion',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _submitting = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .requestAccountDeletion(user.id);
      await ref.read(authProvider.notifier).signOut();
      if (mounted) {
        context.showSuccess('Deletion requested.');
        context.go('/login');
      }
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Delete account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 64,
              color: AppColors.warning,
            ),
            const VSpace(AppDimensions.lg),
            Text(
              'Request account deletion',
              style: AppTextStyles.displayMedium,
              textAlign: TextAlign.center,
            ),
            const VSpace(AppDimensions.md),
            Text(
              'This submits a deletion request for your account. '
              'Your profile will be deactivated and you will be signed out. '
              'Registration and attendance records needed for legitimate '
              'reporting may be retained according to the platform '
              'retention policy.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const VSpace(AppDimensions.xl),
            AppButton(
              label: 'Request deletion',
              icon: Icons.delete_forever_rounded,
              variant: AppButtonVariant.danger,
              isLoading: _submitting,
              onPressed: _request,
            ),
            const VSpace(AppDimensions.sm),
            AppButton(
              label: 'Keep my account',
              variant: AppButtonVariant.ghost,
              onPressed: () => context.pop(),
            ),
          ],
        ),
      ),
    );
  }
}
