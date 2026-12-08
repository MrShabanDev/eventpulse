import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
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

  Future<void> _assign() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final eligible = await ref
        .read(volunteerRepositoryProvider)
        .eligibleUsers(user.id)
        .catchError((_) => <Map<String, dynamic>>[]);
    if (!mounted || eligible.isEmpty) {
      if (mounted) context.showError('No eligible users found.');
      return;
    }

    final picked = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign volunteer'),
        content: SizedBox(
          width: double.infinity,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: eligible.length,
            itemBuilder: (context, i) {
              final u = eligible[i];
              return ListTile(
                leading: AvatarWidget(name: u['full_name'] as String? ?? '?'),
                title: Text(u['full_name'] as String? ?? ''),
                subtitle: Text(u['email'] as String? ?? ''),
                onTap: () => Navigator.pop(context, u),
              );
            },
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;

    try {
      await ref
          .read(volunteerRepositoryProvider)
          .assign(widget.eventId, picked['id'] as String);
      setState(() => _refresh++);
      if (mounted) context.showSuccess('Volunteer assigned.');
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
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
      setState(() => _refresh++);
      if (mounted) context.showSuccess('Volunteer removed.');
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
            );
          }
          final assignments = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(AppDimensions.lg),
            children: [
              AppButton(
                label: 'Assign volunteer',
                icon: Icons.person_add_rounded,
                onPressed: _assign,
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
