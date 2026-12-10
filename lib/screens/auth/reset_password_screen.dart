import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/section_header.dart';

/// Sets a new password after the user taps the Supabase email link
/// (deep link `eventpulse://reset-password` — see README).
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: _password.text),
      );
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {
        // The password was already updated; a sign-out failure must not be
        // reported as a failed password change.
      }
      if (mounted) {
        context.showSuccess('Password updated. Please sign in.');
        context.go('/login');
      }
    } catch (e) {
      if (mounted) context.showError('Could not update password: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Set new password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Choose a new password', style: AppTextStyles.displayMedium),
              const VSpace(AppDimensions.sm),
              Text(
                'At least 8 characters with a letter and a number.',
                style: AppTextStyles.bodyMedium,
              ),
              const VSpace(AppDimensions.xl),
              AppTextField(
                controller: _password,
                label: 'New password',
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                validator: Validators.password,
              ),
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _confirm,
                label: 'Confirm new password',
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                validator: (v) =>
                    Validators.confirmPassword(v, _password.text),
              ),
              const VSpace(AppDimensions.xl),
              AppButton(
                label: 'Update password',
                icon: Icons.check_rounded,
                isLoading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
