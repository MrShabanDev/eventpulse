import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/section_header.dart';

/// Help & support (FAQs + contact).
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & support')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        children: [
          Text('Frequently asked questions', style: AppTextStyles.headline),
          const VSpace(AppDimensions.md),
          const _Faq(
            question: 'How do I get my QR ticket?',
            answer:
                'After registering for an event, your ticket appears under '
                'My Tickets. Show the QR code at the entrance.',
          ),
          const _Faq(
            question: 'Can I register twice for the same event?',
            answer:
                'No. Each attendee can have only one active registration '
                'per event. If you are already registered, your existing '
                'ticket is shown.',
          ),
          const _Faq(
            question: 'Why is my event not visible?',
            answer:
                'Organizer events become public only after an administrator '
                'approves them. Draft and rejected events stay private.',
          ),
          const _Faq(
            question: 'What if my ticket was already scanned?',
            answer:
                'Each ticket can be checked in only once. If someone else '
                'used it first, contact the event organizer.',
          ),
          const VSpace(AppDimensions.xl),
          Text('Contact support', style: AppTextStyles.headline),
          const VSpace(AppDimensions.md),
          AppCard(
            child: ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('support@eventpulse.app'),
              subtitle: const Text('We reply within 2 business days.'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Faq extends StatelessWidget {
  const _Faq({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(question, style: AppTextStyles.title),
            const VSpace(AppDimensions.sm),
            Text(answer, style: AppTextStyles.bodyMedium),
          ],
        ),
      ),
    );
  }
}
