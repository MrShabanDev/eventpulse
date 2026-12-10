import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/validators.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../routing/app_routes.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/category_chip.dart';
import '../../widgets/common/section_header.dart';

/// Account registration (FR-ACC-01/02).
/// Admin accounts are NEVER created here (FR-ACC-03) — they are seeded
/// via SQL (see supabase/seed.sql).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.initialRole = UserRole.attendee});
  final UserRole initialRole;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _university = TextEditingController();
  final _department = TextEditingController();
  final _organization = TextEditingController();
  late UserRole _role;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole == UserRole.organizer ? UserRole.organizer : UserRole.attendee;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    _university.dispose();
    _department.dispose();
    _organization.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    final result = await ref.read(authProvider.notifier).signUp(
          email: _email.text.trim(),
          password: _password.text,
          fullName: _name.text.trim(),
          phone: _phone.text.trim(),
          role: _role,
          university: _university.text.trim().isEmpty
              ? null
              : _university.text.trim(),
          department: _department.text.trim().isEmpty
              ? null
              : _department.text.trim(),
          organizationName: _organization.text.trim().isEmpty
              ? null
              : _organization.text.trim(),
        );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result == SignUpResult.signedIn) {
      context.showSuccess('Account created. Welcome to EventPulse!');
      context.go(AppRoutes.home);
    } else if (result == SignUpResult.emailConfirmationRequired) {
      context.showSuccess('Check your email to confirm your account, then sign in.');
      context.go(AppRoutes.login);
    } else {
      context.showError(
        ref.read(authProvider).error ?? 'Registration failed.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Join EventPulse', style: AppTextStyles.displayMedium),
              const VSpace(AppDimensions.sm),
              Text(
                'Register as an attendee or an organizer. '
                'Organizer events need admin approval before publishing.',
                style: AppTextStyles.bodyMedium,
              ),
              const VSpace(AppDimensions.lg),
              Text('I am joining as', style: AppTextStyles.label),
              const VSpace(AppDimensions.sm),
              Wrap(
                spacing: AppDimensions.sm,
                children: [
                  CategoryChip(
                    label: 'Attendee',
                    selected: _role == UserRole.attendee,
                    onTap: () => setState(() => _role = UserRole.attendee),
                  ),
                  CategoryChip(
                    label: 'Organizer',
                    selected: _role == UserRole.organizer,
                    onTap: () => setState(() => _role = UserRole.organizer),
                  ),
                ],
              ),
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _name,
                label: 'Full name',
                hint: 'Your full name',
                prefixIcon: Icons.person_outline_rounded,
                validator: (v) => Validators.required(v, field: 'Full name'),
              ),
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _email,
                label: 'Email',
                hint: 'you@example.com',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
              ),
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _phone,
                label: 'Phone',
                hint: '+92 300 1234567',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: Validators.phone,
              ),
              if (_role == UserRole.attendee) ...[
                const VSpace(AppDimensions.lg),
                AppTextField(
                  controller: _university,
                  label: 'University (optional)',
                  hint: 'Your university',
                  prefixIcon: Icons.school_outlined,
                ),
                const VSpace(AppDimensions.lg),
                AppTextField(
                  controller: _department,
                  label: 'Department (optional)',
                  hint: 'Your department',
                  prefixIcon: Icons.class_outlined,
                ),
              ],
              if (_role == UserRole.organizer) ...[
                const VSpace(AppDimensions.lg),
                AppTextField(
                  controller: _organization,
                  label: 'Organization (optional)',
                  hint: 'Organization or society name',
                  prefixIcon: Icons.business_outlined,
                ),
              ],
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _password,
                label: 'Password',
                hint: 'At least 8 characters',
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                validator: Validators.password,
              ),
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _confirm,
                label: 'Confirm password',
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                validator: (v) =>
                    Validators.confirmPassword(v, _password.text),
              ),
              const VSpace(AppDimensions.xl),
              AppButton(
                label: 'Create account',
                icon: Icons.person_add_rounded,
                isLoading: _submitting,
                onPressed: _submit,
              ),
              const VSpace(AppDimensions.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Already have an account? ',
                    style: AppTextStyles.bodyMedium,
                  ),
                  TextButton(
                    onPressed: () => context.pop(),
                    child: const Text('Sign in'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
