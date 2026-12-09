import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/avatar_widget.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Volunteer assignment (FR-VOL-01/02). Any registered user can be
/// assigned; volunteers get scanning-only access for this event.
class VolunteersScreen extends ConsumerStatefulWidget {
  const VolunteersScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<VolunteersScreen> createState() => _VolunteersScreenState();
}

class _VolunteersScreenState extends ConsumerState<VolunteersScreen> {
  int _refresh = 0;
  bool _assigning = false;

  Future<void> _assign() async {
    final email = await AppDialogs.input(
      context: context,
      title: 'Assign volunteer',
      hint: 'Volunteer account email',
      validator: Validators.email,
      confirmLabel: 'Find account',
    );
    if (email == null || !mounted) return;
    setState(() => _assigning = true);
    try {
      final picked = await ref.read(volunteerRepositoryProvider).lookupVolunteer(widget.eventId, email);
      if (!mounted) return;
      if (picked == null) {
        context.showError('No active account found for that email.');
        return;
      }
      final confirmed = await AppDialogs.confirm(
        context: context,
        title: 'Assign this volunteer?',
        message: '${picked['full_name']} (${picked['email']}) will be able to scan tickets for this event.',
        confirmLabel: 'Assign',
      );
      if (!confirmed || !mounted) return;
      await ref.read(volunteerRepositoryProvider).assign(widget.eventId, picked['id'] as String);
      if (mounted) {
        setState(() => _refresh++);
        context.showSuccess('Volunteer assigned.');
      }
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
    } finally {
      if (mounted) setState(() => _assigning = false);
    }
  }

  Future<void> _remove(String assignmentId) async {
    final confirmed = await AppDialogs.confirm(
      context: context,
      title: 'Remove volunteer?',
      message: 'This volunteer will lose scanning access for this event.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await ref
          .read(volunteerRepositoryProvider)
          .remove(assignmentId);
      if (mounted) {
        setState(() => _refresh++);
        context.showSuccess('Volunteer removed.');
      }
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Volunteers')),
      body: FutureBuilder(
        key: ValueKey(_refresh),
        future: ref
            .read(volunteerRepositoryProvider)
            .assignmentsForEvent(widget.eventId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading volunteers…');
          }
          if (snapshot.hasError) {
            return ErrorState(
              message: ErrorMessages.friendly(snapshot.error!),
              onRetry: () => setState(() => _refresh++),
            );
          }
          final assignments = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(AppDimensions.lg),
            children: [
              AppButton(
                label: 'Assign volunteer',
                icon: Icons.person_add_rounded,
                isLoading: _assigning,
                onPressed: _assigning ? null : _assign,
              ),
              const VSpace(AppDimensions.lg),
              if (assignments.isEmpty)
                const EmptyState(
                  title: 'No volunteers assigned',
                  message:
                      'Assign volunteers so they can scan tickets at the entrance.',
                  icon: Icons.volunteer_activism_outlined,
                )
              else
                for (final a in assignments)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppDimensions.md),
                    child: AppCard(
                      child: Row(
                        children: [
                          AvatarWidget(name: a.volunteerName ?? '?'),
                          const HSpace(AppDimensions.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.volunteerName ?? 'Volunteer',
                                  style: AppTextStyles.title,
                                ),
                                Text(
                                  a.volunteerEmail ?? '',
                                  style: AppTextStyles.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline_rounded),
                            onPressed: () => _remove(a.id),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
