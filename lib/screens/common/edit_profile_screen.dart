import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/section_header.dart';

/// Edit permitted profile information (FR-ACC-06).
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _university = TextEditingController();
  final _department = TextEditingController();
  final _organization = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    if (user != null) {
      _name.text = user.fullName;
      _phone.text = user.phone;
      _university.text = user.university ?? '';
      _department.text = user.department ?? '';
      _organization.text = user.organizationName ?? '';
      _loaded = true;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _university.dispose();
    _department.dispose();
    _organization.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _saving = true);
    try {
      final updated = user.copyWith(
        fullName: _name.text.trim(),
        phone: _phone.text.trim(),
        university: _university.text.trim().isEmpty
            ? null
            : _university.text.trim(),
        department: _department.text.trim().isEmpty
            ? null
            : _department.text.trim(),
        organizationName: _organization.text.trim().isEmpty
            ? null
            : _organization.text.trim(),
        clearUniversity: _university.text.trim().isEmpty,
        clearDepartment: _department.text.trim().isEmpty,
        clearOrganizationName: _organization.text.trim().isEmpty,
      );
      await ref.read(authRepositoryProvider).updateProfile(updated);
      if (!mounted || ref.read(currentUserProvider)?.id != user.id) return;
      ref.read(authProvider.notifier).updateLocalProfile(updated);
      if (mounted) {
        context.showSuccess('Profile updated.');
        context.pop();
      }
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final isAttendee = user?.isAttendee ?? false;
    final isOrganizer = user?.isOrganizer ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _name,
                label: 'Full name *',
                validator: (v) => Validators.required(v, field: 'Full name'),
              ),
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _phone,
                label: 'Phone *',
                keyboardType: TextInputType.phone,
                validator: Validators.phone,
              ),
              if (isAttendee) ...[
                const VSpace(AppDimensions.lg),
                AppTextField(
                  controller: _university,
                  label: 'University',
                ),
                const VSpace(AppDimensions.lg),
                AppTextField(
                  controller: _department,
                  label: 'Department',
                ),
              ],
              if (isOrganizer) ...[
                const VSpace(AppDimensions.lg),
                AppTextField(
                  controller: _organization,
                  label: 'Organization',
                ),
              ],
              const VSpace(AppDimensions.xl),
              AppButton(
                label: 'Save changes',
                icon: Icons.save_rounded,
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
