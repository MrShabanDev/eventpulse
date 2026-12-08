import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_dimensions.dart';
import '../core/theme/app_text_styles.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/section_header.dart';

/// Shown when Supabase has not been configured for this build.
/// Explains exactly what to do — never a blank crash (NFR-REL-06).
class SetupRequiredScreen extends StatelessWidget {
  const SetupRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Setup Required')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
              ),
              child: const Icon(
                Icons.settings_suggest_rounded,
                size: 36,
                color: AppColors.warning,
              ),
            ),
            const VSpace(AppDimensions.lg),
            Text('Backend not configured', style: AppTextStyles.displayMedium),
            const VSpace(AppDimensions.sm),
            Text(
              'EventPulse uses Supabase for authentication, database and '
              'storage. This build was launched without Supabase credentials, '
              'so no data can be loaded.',
              style: AppTextStyles.bodyMedium,
            ),
            const VSpace(AppDimensions.xl),
            Text('How to fix it', style: AppTextStyles.headline),
            const VSpace(AppDimensions.md),
            const _Step(
              number: '1',
              text: 'Create a free project at supabase.com',
            ),
            const _Step(
              number: '2',
              text: 'Run supabase/schema.sql in the SQL editor',
            ),
            const _Step(
              number: '3',
              text: 'Copy your Project URL and anon key from '
                  'Settings → API',
            ),
            const _Step(
              number: '4',
              text: 'Re-run with --dart-define flags (see README)',
            ),
            const VSpace(AppDimensions.xl),
            const AppButton(
              label: 'Open README instructions',
              onPressed: null,
              variant: AppButtonVariant.outline,
            ),
            const VSpace(AppDimensions.sm),
            Text(
              'Full step-by-step instructions are in README.md → '
              'Backend Setup.',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: AppTextStyles.caption.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const HSpace(AppDimensions.md),
          Expanded(child: Text(text, style: AppTextStyles.bodyMedium)),
        ],
      ),
    );
  }
}
