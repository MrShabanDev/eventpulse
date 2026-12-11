import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/connectivity_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../models/app_event.dart';
import '../../models/user_profile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../routing/app_routes.dart';
import '../../widgets/ep/ep.dart';
import 'already_registered_screen.dart';
import 'event_full_screen.dart';
import 'widgets/premium_target_widgets.dart';
import 'widgets/target_navigation.dart';

/// Screens 09 and 10. Registration remains an atomic server-side RPC; an
/// existing ticket is resolved for the current user before offering the form.
class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  bool _submitting = false;

  Future<void> _confirm() async {
    if (_submitting) return;
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) return;
    final eventId = widget.eventId;
    final repository = ref.read(registrationRepositoryProvider);
    final connectivity = ref.read(connectivityServiceProvider);
    bool stillCurrent() =>
        mounted &&
        widget.eventId == eventId &&
        ref.read(currentUserProvider)?.id == userId;

    setState(() => _submitting = true);
    try {
      final online = await connectivity.isOnline;
      if (!stillCurrent()) return;
      if (!online) {
        context.showError(
          'No internet connection. The operation has not been completed.',
        );
        return;
      }
      final ticket = await repository.registerForEvent(eventId);
      if (!stillCurrent()) return;
      ref.invalidate(myTicketsProvider);
      ref.invalidate(myRegistrationsProvider);
      ref.invalidate(eventDetailProvider(eventId));
      ref.invalidate(
        registrationTicketProvider((eventId: eventId, userId: userId)),
      );
      context.go(AppRoutes.registrationSuccessPath(ticket.eventId));
    } catch (error) {
      if (!stillCurrent()) return;
      // The RPC is idempotent. If its response was lost, reconcile without
      // creating another registration or claiming an invalidated ticket works.
      final existing = await repository
          .existingTicket(eventId, userId)
          .catchError((_) => null);
      if (!stillCurrent()) return;
      if (existing != null) {
        ref.invalidate(myTicketsProvider);
        ref.invalidate(myRegistrationsProvider);
        ref.invalidate(eventDetailProvider(eventId));
        ref.invalidate(
          registrationTicketProvider((eventId: eventId, userId: userId)),
        );
        return;
      }
      // Capacity or event status may have changed since the review loaded.
      ref.invalidate(eventDetailProvider(eventId));
      context.showError(ErrorMessages.friendly(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventAsync = ref.watch(eventDetailProvider(widget.eventId));
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return _statusScaffold(
        EPErrorState(
          message: 'Sign in to view your registration.',
          onBack: () => targetBack(context, AppRoutes.home),
        ),
      );
    }
    final ticketKey = (eventId: widget.eventId, userId: user.id);
    final ticketAsync = ref.watch(registrationTicketProvider(ticketKey));

    return eventAsync.when(
      loading: () =>
          _statusScaffold(const EPSpinner(message: 'Loading event…')),
      error: (error, _) => _statusScaffold(
        EPErrorState(
          message: ErrorMessages.friendly(error),
          onRetry: () => ref.invalidate(eventDetailProvider(widget.eventId)),
          onBack: () => targetBack(context, AppRoutes.home),
        ),
      ),
      data: (event) {
        return ticketAsync.when(
          skipLoadingOnRefresh: false,
          skipLoadingOnReload: false,
          loading: () => _statusScaffold(
            const EPSpinner(message: 'Checking your registration…'),
          ),
          error: (error, _) => _statusScaffold(
            EPErrorState(
              message: ErrorMessages.friendly(error),
              onRetry: () =>
                  ref.invalidate(registrationTicketProvider(ticketKey)),
              onBack: () =>
                  targetBack(context, AppRoutes.eventDetailsPath(event.id)),
            ),
          ),
          data: (ticket) {
            if (ticket != null) {
              return AlreadyRegisteredScreen(event: event, ticket: ticket);
            }
            if (event.isApproved && event.isUpcoming && event.isFull) {
              return EventFullScreen(event: event);
            }
            if (!event.isApproved || !event.isUpcoming) {
              return _statusScaffold(
                EPErrorState(
                  message: 'Registration is closed for this event.',
                  onBack: () =>
                      targetBack(context, AppRoutes.eventDetailsPath(event.id)),
                ),
              );
            }
            return _review(context, event, user);
          },
        );
      },
    );
  }

  Widget _statusScaffold(Widget child) => Scaffold(
    backgroundColor: AppColors.mist,
    body: TargetBackground(child: SafeArea(child: child)),
  );

  Widget _review(BuildContext context, AppEvent event, UserProfile user) {
    final fields = <(String, String?)>[
      ('Full name', user.fullName),
      ('Email', user.email),
      ('Phone', user.phone),
      ('University', user.university),
      ('Department', user.department),
    ];
    return Scaffold(
      backgroundColor: AppColors.mist,
      body: TargetBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  TargetReveal(
                    child: TargetHeader(
                      title: 'Review registration',
                      subtitle: 'Step 2 of 2',
                      onBack: () => targetBack(
                        context,
                        AppRoutes.eventDetailsPath(event.id),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const TargetReveal(index: 1, child: _RegistrationProgress()),
                  const SizedBox(height: 16),
                  TargetReveal(
                    index: 2,
                    child: TargetEventSummary(event: event),
                  ),
                  const SizedBox(height: 16),
                  EPCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        for (var i = 0; i < fields.length; i++) ...[
                          TargetReveal(
                            index: i + 3,
                            child: _ReviewField(
                              label: fields[i].$1,
                              value: fields[i].$2,
                            ),
                          ),
                          if (i != fields.length - 1) const Divider(height: 1),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TargetReveal(
                    index: 6,
                    child: EPCard(
                      color: AppColors.accentSoft,
                      elevated: false,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.mail_outline_rounded,
                            color: AppColors.teal,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Free entry, no payment',
                                  style: AppTextStyles.label,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  user.emailEnabled
                                      ? 'Email confirmation is sent when enabled and the service is available.'
                                      : 'Email confirmations are disabled in your settings.',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TargetReveal(
                    index: 7,
                    child: EPPrimaryButton(
                      label: 'Confirm registration',
                      trailingIcon: Icons.arrow_forward_rounded,
                      isLoading: _submitting,
                      onPressed: _submitting ? null : _confirm,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TargetReveal(
                    index: 8,
                    child: TextButton(
                      onPressed: () => targetBack(
                        context,
                        AppRoutes.eventDetailsPath(event.id),
                      ),
                      child: const Text('Back to details'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The visible subtitle already announces the step; the animated bars are
/// decorative and finish immediately when reduced motion is requested.
class _RegistrationProgress extends StatelessWidget {
  const _RegistrationProgress();

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.of(context).disableAnimations;
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < 2; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
                duration: reduced
                    ? Duration.zero
                    : Duration(milliseconds: 650 + i * 120),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) => Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      key: ValueKey('registration-progress-$i'),
                      widthFactor: value,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: i == 0
                              ? AppColors.primaryGradient
                              : const LinearGradient(
                                  colors: [AppColors.teal, AppColors.emerald],
                                ),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewField extends StatelessWidget {
  const _ReviewField({required this.label, required this.value});
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final present = value?.trim().isNotEmpty == true;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                const SizedBox(height: 2),
                Text(
                  present ? value!.trim() : 'Not provided',
                  style: AppTextStyles.label.copyWith(
                    color: present ? AppColors.abyss : AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),
          if (present) ...[
            const SizedBox(width: 12),
            const Icon(
              Icons.check_circle_outline_rounded,
              size: 19,
              color: AppColors.emerald,
            ),
          ],
        ],
      ),
    );
  }
}
