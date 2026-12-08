import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/rating_stars.dart';
import '../../widgets/common/section_header.dart';

/// Optional feedback (FR-FBK-01/02/03, UC-08). Dismissing never affects
/// the account, registration or ticket.
class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _comment = TextEditingController();
  int _rating = 0;
  bool _submitting = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      context.showError('Please select a star rating.');
      return;
    }
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _submitting = true);
    try {
      await ref.read(feedbackRepositoryProvider).submit(
            eventId: widget.eventId,
            attendeeId: user.id,
            rating: _rating,
            comment: _comment.text.trim().isEmpty
                ? null
                : _comment.text.trim(),
          );
      if (mounted) {
        context.showSuccess('Thanks for your feedback!');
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
      appBar: AppBar(title: const Text('Rate this event')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('How was your experience?', style: AppTextStyles.headline),
            const VSpace(AppDimensions.sm),
            Text(
              'Feedback is optional and helps organizers improve. '
              'You can skip this anytime.',
              style: AppTextStyles.bodyMedium,
            ),
            const VSpace(AppDimensions.xl),
            Center(
              child: RatingStars(
                rating: _rating,
                onChanged: (v) => setState(() => _rating = v),
              ),
            ),
            const VSpace(AppDimensions.xl),
            AppTextField(
              controller: _comment,
              label: 'Comment (optional)',
              hint: 'Share your thoughts…',
              isMultiline: true,
            ),
            const VSpace(AppDimensions.xl),
            AppButton(
              label: 'Submit feedback',
              icon: Icons.send_rounded,
              isLoading: _submitting,
              onPressed: _submit,
            ),
            const VSpace(AppDimensions.sm),
            AppButton(
              label: 'Skip',
              variant: AppButtonVariant.ghost,
              onPressed: () => context.pop(),
            ),
          ],
        ),
      ),
    );
  }
}
