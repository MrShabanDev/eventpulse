import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../core/services/event_draft_service.dart';
import '../../core/services/image_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/extensions.dart';
import '../../core/utils/result.dart';
import '../../core/utils/validators.dart';
import '../../models/app_event.dart';
import '../../models/enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/ep/ep_header.dart';

/// Create / edit event (FR-EVT-01..06). The three form steps share one draft
/// ID so retrying a partially completed save does not create another event.
class CreateEventScreen extends ConsumerStatefulWidget {
  const CreateEventScreen({super.key, this.eventId});

  final String? eventId;

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _venue = TextEditingController();
  final _capacity = TextEditingController();
  final _contactEmail = TextEditingController();
  final _contactPhone = TextEditingController();
  late final String _draftId;

  String? _categoryId;
  DateTime? _date;
  TimeOfDay? _start;
  TimeOfDay? _end;
  Uint8List? _posterBytes;
  String? _posterExtension;
  AppEvent? _loadedEvent;
  String? _loadError;
  int _step = 0;
  bool _loaded = false;
  bool _submitting = false;
  bool _reviewMayHaveCompleted = false;

  bool get isEdit => widget.eventId != null;

  @override
  void initState() {
    super.initState();
    _draftId = widget.eventId ?? const Uuid().v4();
    if (isEdit) _loadExisting();
  }

  Future<void> _loadExisting() async {
    if (mounted) setState(() => _loadError = null);
    try {
      final event = await ref.read(eventRepositoryProvider).getById(_draftId);
      if (!mounted) return;
      _title.text = event.title;
      _description.text = event.description;
      _venue.text = event.venue;
      _capacity.text = event.capacity.toString();
      _contactEmail.text = event.contactEmail ?? '';
      _contactPhone.text = event.contactPhone ?? '';
      setState(() {
        _loadedEvent = event;
        _categoryId = event.categoryId;
        _date = event.date;
        _start = TimeOfDay.fromDateTime(event.startTime.toLocal());
        _end = TimeOfDay.fromDateTime(event.endTime.toLocal());
        _loaded = true;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = ErrorMessages.friendly(e));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _venue.dispose();
    _capacity.dispose();
    _contactEmail.dispose();
    _contactPhone.dispose();
    super.dispose();
  }

  DateTime _combine(DateTime date, TimeOfDay time) =>
      DateTime(date.year, date.month, date.day, time.hour, time.minute);

  Future<void> _pickDate() async {
    final first = DateUtils.dateOnly(DateTime.now());
    final last = first.add(const Duration(days: 365 * 2));
    var initial = DateUtils.dateOnly(_date ?? first.add(const Duration(days: 7)));
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (mounted && picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (isStart ? _start : _end) ??
          const TimeOfDay(hour: 10, minute: 0),
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _pickPoster() async {
    try {
      final poster = await ImageService(ImagePicker()).pickPoster();
      if (!mounted || poster == null) return;
      setState(() {
        _posterBytes = poster.bytes;
        _posterExtension = poster.extension;
      });
    } on FormatException catch (e) {
      if (mounted) context.showError(e.message);
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
    }
  }

  bool _validCategory() {
    final categories = ref.read(categoriesProvider).valueOrNull;
    return categories != null && categories.any((c) => c.id == _categoryId);
  }

  String? _dateTimeError() {
    final dateError = Validators.eventDate(_date);
    if (dateError != null) return dateError;
    if (_start == null || _end == null) return 'Please pick a start and end time.';
    return Validators.endAfterStart(_combine(_date!, _start!), _combine(_date!, _end!));
  }

  void _next() {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    if (_step == 0 && !_validCategory()) {
      context.showError('Please choose an available category.');
      return;
    }
    if (_step == 1) {
      final error = _dateTimeError();
      if (error != null) {
        context.showError(error);
        return;
      }
    }
    setState(() => _step++);
  }

  // Save draft is available from every step, but the current database schema
  // requires the same mandatory fields for a draft. Show the missing step.
  bool _validateAll() {
    String? issue;
    int? step;
    if (Validators.required(_title.text, field: 'Title') != null ||
        Validators.required(_description.text, field: 'Description') != null) {
      step = 0;
      issue = 'Complete the event title and description.';
    } else if (!_validCategory()) {
      step = 0;
      issue = 'Please choose an available category.';
    } else if (_dateTimeError() != null) {
      step = 1;
      issue = _dateTimeError();
    } else if (Validators.required(_venue.text, field: 'Venue') != null ||
        Validators.positiveInt(_capacity.text) != null) {
      step = 1;
      issue = 'Enter a venue and a positive capacity.';
    } else if (_contactEmail.text.trim().isNotEmpty &&
        Validators.email(_contactEmail.text) != null) {
      step = 2;
      issue = 'Enter a valid contact email address.';
    }
    if (issue == null) return true;
    setState(() => _step = step!);
    context.showError(issue);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _formKey.currentState?.validate();
    });
    return false;
  }

  Future<void> _save({required bool submit}) async {
    if (_submitting || !_validateAll()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    // Capture the entire form before awaiting: the screen may be disposed or
    // the user may sign out while the backend or image upload is in flight.
    final draft = AppEvent(
      id: _draftId,
      organizerId: _loadedEvent?.organizerId ?? user.id,
      title: _title.text.trim(),
      description: _description.text.trim(),
      categoryId: _categoryId!,
      date: _date!,
      startTime: _combine(_date!, _start!),
      endTime: _combine(_date!, _end!),
      venue: _venue.text.trim(),
      capacity: int.parse(_capacity.text.trim()),
      status: _loadedEvent?.status ?? EventStatus.draft,
      posterUrl: _loadedEvent?.posterUrl,
      contactEmail: _contactEmail.text.trim().isEmpty ? null : _contactEmail.text.trim(),
      contactPhone: _contactPhone.text.trim().isEmpty ? null : _contactPhone.text.trim(),
    );
    final service = EventDraftService(ref.read(eventRepositoryProvider));
    final posterBytes = _posterBytes;
    final posterExtension = _posterExtension;
    setState(() => _submitting = true);
    try {
      final result = await service.save(
        draft: draft,
        isNew: !isEdit,
        submit: submit,
        reviewMayHaveCompleted: _reviewMayHaveCompleted,
        posterBytes: posterBytes,
        posterExtension: posterExtension,
        onReviewAttempt: () => _reviewMayHaveCompleted = true,
      );
      if (!mounted || ref.read(currentUserProvider)?.id != user.id) return;
      ref.invalidate(myEventsProvider);
      switch (result) {
        case EventDraftSaveResult.saved:
          context.showSuccess('Draft saved.');
          break;
        case EventDraftSaveResult.submitted:
          context.showSuccess('Event submitted for review.');
          break;
        case EventDraftSaveResult.alreadySubmitted:
          context.showInfo('This event was already submitted. Check My events for its current status.');
          break;
      }
      context.pop();
    } catch (e) {
      if (!mounted || ref.read(currentUserProvider)?.id != user.id) return;
      ref.invalidate(myEventsProvider);
      final message = e is EventNotEditableException
          ? e.message
          : ErrorMessages.friendly(e);
      context.showError(!isEdit && e is! EventNotEditableException
          ? '$message A draft may have been saved. Retry here or check My events before starting a new event.'
          : message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isEdit && !_loaded) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit event')),
        body: _loadError == null
            ? const LoadingState(message: 'Loading event…')
            : ErrorState(message: _loadError!, onRetry: _loadExisting),
      );
    }
    final categoriesAsync = ref.watch(categoriesProvider);
    final stepTitle = ['Basics', 'Date and venue', 'Poster and contact'][_step];
    final existingPoster = _loadedEvent?.posterUrl != null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 2 * AppDimensions.lg).clamp(0.0, double.infinity).toDouble(),
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                EPHeader(
                  title: isEdit ? 'Edit event' : 'Create event',
                  subtitle: 'Step ${_step + 1} of 3 · $stepTitle',
                  onBack: () => context.pop(),
                ),
                const VSpace(AppDimensions.lg),
                Semantics(
                  label: 'Step ${_step + 1} of 3, $stepTitle',
                  child: Row(children: List.generate(3, (index) => Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: index == 2 ? 0 : 6),
                      decoration: BoxDecoration(
                        color: index <= _step ? AppColors.teal : AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ))),
                ),
                const VSpace(AppDimensions.xl),
                AbsorbPointer(
                  absorbing: _submitting,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_step == 0) ...[
                          AppTextField(
                            controller: _title,
                            label: 'Event title *',
                            hint: 'e.g. Annual Tech Conference',
                            validator: (v) => Validators.required(v, field: 'Title'),
                          ),
                          const VSpace(AppDimensions.lg),
                          Text('Category *', style: AppTextStyles.label),
                          const VSpace(AppDimensions.sm),
                          categoriesAsync.when(
                            data: (categories) => DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: categories.any((c) => c.id == _categoryId) ? _categoryId : null,
                              hint: const Text('Select category', overflow: TextOverflow.ellipsis),
                              items: categories.map((c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(c.name, overflow: TextOverflow.ellipsis),
                              )).toList(),
                              onChanged: (v) => setState(() => _categoryId = v),
                            ),
                            loading: () => const LinearProgressIndicator(),
                            error: (_, __) => TextButton(
                              onPressed: () => ref.invalidate(categoriesProvider),
                              child: const Text('Could not load categories. Try again.'),
                            ),
                          ),
                          const VSpace(AppDimensions.lg),
                          AppTextField(
                            controller: _description,
                            label: 'Description *',
                            hint: 'What is this event about?',
                            isMultiline: true,
                            validator: (v) => Validators.required(v, field: 'Description'),
                          ),
                        ],
                        if (_step == 1) ...[
                          _pickerTile(
                            label: 'Date *',
                            value: _date == null ? 'Pick date' : '${_date!.day}/${_date!.month}/${_date!.year}',
                            onTap: _pickDate,
                          ),
                          const VSpace(AppDimensions.lg),
                          Row(children: [
                            Expanded(child: _pickerTile(
                              label: 'Start time *',
                              value: _start?.format(context) ?? 'Pick time',
                              onTap: () => _pickTime(true),
                            )),
                            const HSpace(AppDimensions.md),
                            Expanded(child: _pickerTile(
                              label: 'End time *',
                              value: _end?.format(context) ?? 'Pick time',
                              onTap: () => _pickTime(false),
                            )),
                          ]),
                          const VSpace(AppDimensions.lg),
                          AppTextField(
                            controller: _venue,
                            label: 'Venue *',
                            hint: 'Hall / address',
                            validator: (v) => Validators.required(v, field: 'Venue'),
                          ),
                          const VSpace(AppDimensions.lg),
                          AppTextField(
                            controller: _capacity,
                            label: 'Capacity *',
                            hint: 'e.g. 100',
                            keyboardType: TextInputType.number,
                            validator: Validators.positiveInt,
                          ),
                        ],
                        if (_step == 2) ...[
                          Text('Poster (optional · JPG/PNG/WebP, max 5 MB)', style: AppTextStyles.label),
                          const VSpace(AppDimensions.sm),
                          AppCard(
                            onTap: _pickPoster,
                            child: Row(children: [
                              Icon(
                                _posterBytes != null || existingPoster ? Icons.check_circle_rounded : Icons.image_outlined,
                                color: _posterBytes != null || existingPoster ? AppColors.success : AppColors.primary,
                              ),
                              const HSpace(AppDimensions.md),
                              Expanded(child: Text(
                                _posterBytes != null ? 'New poster selected' : existingPoster ? 'Poster uploaded' : 'Tap to choose a poster',
                                style: AppTextStyles.bodyMedium,
                              )),
                            ]),
                          ),
                          const VSpace(AppDimensions.lg),
                          AppTextField(
                            controller: _contactEmail,
                            label: 'Contact email (optional)',
                            hint: 'organizer@example.com',
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) => (v == null || v.trim().isEmpty) ? null : Validators.email(v),
                          ),
                          const VSpace(AppDimensions.lg),
                          AppTextField(
                            controller: _contactPhone,
                            label: 'Contact phone (optional)',
                            hint: '+92 300 1234567',
                            keyboardType: TextInputType.phone,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                const VSpace(AppDimensions.xl),
                if (_step < 2)
                  AppButton(label: 'Next', icon: Icons.arrow_forward_rounded, onPressed: _submitting ? null : _next)
                else
                  AppButton(
                    label: 'Submit for review',
                    icon: Icons.send_rounded,
                    isLoading: _submitting,
                    onPressed: () => _save(submit: true),
                  ),
                const VSpace(AppDimensions.sm),
                AppButton(
                  label: 'Save draft',
                  variant: AppButtonVariant.outline,
                  isLoading: _submitting,
                  onPressed: () => _save(submit: false),
                ),
                if (_step > 0) ...[
                  const VSpace(AppDimensions.sm),
                  AppButton(
                    label: 'Back',
                    variant: AppButtonVariant.ghost,
                    onPressed: _submitting ? null : () => setState(() => _step--),
                  ),
                ],
                const VSpace(AppDimensions.sm),
                Text(
                  'Drafts require the marked fields. Events become public only after admin approval.',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.center,
                ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pickerTile({required String label, required String value, required VoidCallback onTap}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: AppDimensions.sm),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          child: Container(
            height: AppDimensions.fieldHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              color: AppColors.surface,
            ),
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppTextStyles.bodyMedium),
          ),
        ),
      ],
    );
  }
}
