import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/section_header.dart';

/// Sign-in (FR-ACC-04).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  bool _resending = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    final ok = await ref
        .read(authProvider.notifier)
        .signIn(_email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      context.go(AppRoutes.home);
    } else {
      context.showError(
        ref.read(authProvider).error ?? 'Sign-in failed. Please try again.',
      );
    }
  }

  Future<void> _resendConfirmation() async {
    final email = await AppDialogs.input(
      context: context,
      title: 'Resend confirmation',
      hint: 'Your account email',
      initialValue: _email.text.trim(),
      validator: Validators.email,
      confirmLabel: 'Send email',
    );
    if (email == null || !mounted) return;
    setState(() => _resending = true);
    try {
      await ref.read(authRepositoryProvider).resendConfirmation(email);
      if (mounted) context.showSuccess('If the account needs confirmation, check your email.');
    } catch (_) {
      if (mounted) context.showError('Could not request a confirmation email. Please try again.');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const VSpace(AppDimensions.xxxl),
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: AppColors.brandGradient,
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusLg),
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const HSpace(AppDimensions.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Welcome back', style: AppTextStyles.displayMedium),
                        Text(
                          'Sign in to EventPulse',
                          style: AppTextStyles.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                const VSpace(AppDimensions.xxl),
                AppTextField(
                  controller: _email,
                  label: 'Email',
                  hint: 'you@example.com',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                  autofillHints: const [AutofillHints.email],
                ),
                const VSpace(AppDimensions.lg),
                AppTextField(
                  controller: _password,
                  label: 'Password',
                  hint: 'Your password',
                  prefixIcon: Icons.lock_outline_rounded,
                  isPassword: true,
                  validator: Validators.password,
                  onSubmitted: (_) => _submit(),
                  autofillHints: const [AutofillHints.password],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push(AppRoutes.forgotPassword),
                    child: const Text('Forgot password?'),
                  ),
                ),
                const VSpace(AppDimensions.md),
                AppButton(
                  label: 'Sign in',
                  icon: Icons.login_rounded,
                  isLoading: _submitting,
                  onPressed: _submit,
                ),
                TextButton(
                  onPressed: _resending ? null : _resendConfirmation,
                  child: Text(_resending ? 'Requesting…' : 'Resend confirmation email'),
                ),
                const VSpace(AppDimensions.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account? ",
                      style: AppTextStyles.bodyMedium,
                    ),
                    TextButton(
                      onPressed: () => context.push(AppRoutes.register),
                      child: const Text('Create account'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
