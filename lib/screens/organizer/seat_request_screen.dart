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
import '../../widgets/common/category_chip.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';

/// Additional-seat request (FR-SEA-01..04, UC-04).
/// Policy: 2 or 3 seats per request; one pending request per event;
/// capacity changes only after admin approval (FR-SEA-06/07).
class SeatRequestScreen extends ConsumerStatefulWidget {
  const SeatRequestScreen({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<SeatRequestScreen> createState() => _SeatRequestScreenState();
}

class _SeatRequestScreenState extends ConsumerState<SeatRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  int _quantity = 2;
  bool _submitting = false;
  late Future<(bool, int)> _requestInfo;

  @override
  void initState() {
    super.initState();
    _requestInfo = _loadRequestInfo();
  }

  Future<(bool, int)> _loadRequestInfo() async {
    final repository = ref.read(seatRequestRepositoryProvider);
    return (await repository.hasPending(widget.eventId), await repository.maxSeatsAllowed());
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _submitting = true);
    try {
      await ref.read(seatRequestRepositoryProvider).request(
            eventId: widget.eventId,
            organizerId: user.id,
            quantity: _quantity,
            reason: _reason.text.trim(),
          );
      if (mounted) {
        context.showSuccess('Seat request submitted for admin review.');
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
      appBar: AppBar(title: const Text('Request additional seats')),
      body: FutureBuilder<(bool, int)>(
        future: _requestInfo,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingState(message: 'Checking request policy…');
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return ErrorState(message: ErrorMessages.friendly(snapshot.error ?? 'Unknown error'),
              onRetry: () => setState(() => _requestInfo = _loadRequestInfo()));
          }
          final (hasPending, maxSeats) = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Your event is at capacity. Request ${maxSeats == 2 ? '2' : '2 or 3'} extra '
                    'seats — an administrator must approve before capacity changes.',
                    style: AppTextStyles.bodyMedium,
                  ),
                  const VSpace(AppDimensions.lg),
                  Text('Seats requested', style: AppTextStyles.label),
                  const VSpace(AppDimensions.sm),
                  Wrap(
                    spacing: AppDimensions.sm,
                    children: [
                      CategoryChip(
                        label: '+2 seats',
                        selected: _quantity == 2,
                        onTap: () => setState(() => _quantity = 2),
                      ),
                      if (maxSeats >= 3) CategoryChip(
                        label: '+3 seats',
                        selected: _quantity == 3,
                        onTap: () => setState(() => _quantity = 3),
                      ),
                    ],
                  ),
                  const VSpace(AppDimensions.lg),
                  AppTextField(
                    controller: _reason,
                    label: 'Reason *',
                    hint: 'Why are more seats needed?',
                    isMultiline: true,
                    validator: Validators.seatReason,
                  ),
                  const VSpace(AppDimensions.xl),
                  AppButton(
                    label: hasPending
                        ? 'Request already pending'
                        : 'Submit request',
                    icon: Icons.event_seat_rounded,
                    isLoading: _submitting,
                    onPressed: hasPending ? null : _submit,
                  ),
                  if (hasPending) ...[
                    const VSpace(AppDimensions.sm),
                    Text(
                      'You already have a pending request for this event. '
                      'Wait for the admin decision.',
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
