import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/section_header.dart';

/// Report an event (FR-REG-12). Reviewed by admins (FR-ADM-05).
class ReportEventScreen extends ConsumerStatefulWidget {
  const ReportEventScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<ReportEventScreen> createState() => _ReportEventScreenState();
}

class _ReportEventScreenState extends ConsumerState<ReportEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _comment = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _reason.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _submitting = true);
    try {
      await ref.read(reportRepositoryProvider).submit(
            eventId: widget.eventId,
            reportedBy: user.id,
            reason: _reason.text.trim(),
            comment: _comment.text.trim().isEmpty
                ? null
                : _comment.text.trim(),
          );
      if (mounted) {
        context.showSuccess('Report submitted. Thank you.');
        context.pop();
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
      appBar: AppBar(title: const Text('Report event')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Report this event', style: AppTextStyles.headline),
              const VSpace(AppDimensions.sm),
              Text(
                'Our team reviews every report. Please describe the issue.',
                style: AppTextStyles.bodyMedium,
              ),
              const VSpace(AppDimensions.xl),
              AppTextField(
                controller: _reason,
                label: 'Reason',
                hint: 'e.g. Incorrect information',
                validator: (v) => Validators.required(v, field: 'Reason'),
              ),
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _comment,
                label: 'Details (optional)',
                hint: 'Anything else we should know?',
                isMultiline: true,
              ),
              const VSpace(AppDimensions.xl),
              AppButton(
                label: 'Submit report',
                icon: Icons.flag_rounded,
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
