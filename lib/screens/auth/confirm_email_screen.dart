import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../routing/app_routes.dart';
import '../../widgets/ep/ep.dart';

/// The Supabase auth listener handles a valid deep-link session. This fallback
/// does not claim a link succeeded when it is expired or cannot be verified.
class ConfirmEmailScreen extends StatelessWidget {
  const ConfirmEmailScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: Padding(
      padding: const EdgeInsets.all(20),
      child: EPEmptyState(
        icon: Icons.mark_email_read_outlined,
        title: 'Email confirmation',
        message: 'If your link is valid, EventPulse will open your account. Otherwise, return to sign in or request a new confirmation email.',
        actionLabel: 'Go to sign in',
        onAction: () => context.go(AppRoutes.login),
      ),
    ))),
  );
}
