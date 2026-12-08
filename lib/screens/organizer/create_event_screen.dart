import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../../widgets/common/loading_state.dart';
import '../../widgets/common/section_header.dart';
import 'package:image_picker/image_picker.dart';

/// Create / edit event form (FR-EVT-01..06, UC-01).
/// Fields: title, description, category, date, start/end, venue,
/// capacity, poster, contact (FR-EVT-02).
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

  String? _categoryId;
  DateTime? _date;
  TimeOfDay? _start;
  TimeOfDay? _end;
  Uint8List? _posterBytes;
  String? _posterExtension;
  String? _existingPosterUrl;
  bool _loaded = false;
  bool _submitting = false;

  bool get isEdit => widget.eventId != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) _loadExisting();
  }

  Future<void> _loadExisting() async {
    try {
      final event = await ref
          .read(eventRepositoryProvider)
          .getById(widget.eventId!);
      _title.text = event.title;
      _description.text = event.description;
      _venue.text = event.venue;
      _capacity.text = event.capacity.toString();
      _contactEmail.text = event.contactEmail ?? '';
      _contactPhone.text = event.contactPhone ?? '';
      _categoryId = event.categoryId;
      _date = event.date;
      _start = TimeOfDay.fromDateTime(event.startTime);
      _end = TimeOfDay.fromDateTime(event.endTime);
      _existingPosterUrl = event.posterUrl;
      setState(() => _loaded = true);
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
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
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (isStart ? _start : _end) ?? const TimeOfDay(hour: 10, minute: 0),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _start = picked;
        } else {
          _end = picked;
        }
      });
    }
  }

  Future<void> _pickPoster() async {
    try {
      final poster = await ImageService(ImagePicker()).pickPoster();
      if (poster != null) {
        setState(() {
          _posterBytes = poster.bytes;
          _posterExtension = poster.extension;
        });
      }
    } on FormatException catch (e) {
      if (mounted) context.showError(e.message);
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
    }
  }

  Future<void> _save({required bool submit}) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_categoryId == null) {
      context.showError('Please select a category.');
      return;
    }
    if (_date == null || _start == null || _end == null) {
      context.showError('Please pick date and time.');
      return;
    }
    final start = _combine(_date!, _start!);
    final end = _combine(_date!, _end!);
    final timeError = Validators.endAfterStart(start, end);
    if (timeError != null) {
      context.showError(timeError);
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _submitting = true);
    try {
      final repo = ref.read(eventRepositoryProvider);
      AppEvent event;

      if (isEdit) {
        final existing = await repo.getById(widget.eventId!);
        var posterUrl = existing.posterUrl;
        if (_posterBytes != null) {
          posterUrl = await repo.uploadPoster(
            eventId: existing.id,
            bytes: _posterBytes!,
            contentType: 'image/${_posterExtension == 'jpg' ? 'jpeg' : _posterExtension}',
            extension: _posterExtension!,
          );
        }
        event = existing.copyWith(
          title: _title.text.trim(),
          description: _description.text.trim(),
          categoryId: _categoryId,
          date: _date,
          startTime: start,
          endTime: end,
          venue: _venue.text.trim(),
          capacity: int.parse(_capacity.text.trim()),
          posterUrl: posterUrl,
          contactEmail: _contactEmail.text.trim().isEmpty
              ? null
              : _contactEmail.text.trim(),
          contactPhone: _contactPhone.text.trim().isEmpty
              ? null
              : _contactPhone.text.trim(),
        );
        await repo.update(event);
      } else {
        event = AppEvent(
          id: '',
          organizerId: user.id,
          title: _title.text.trim(),
          description: _description.text.trim(),
          categoryId: _categoryId!,
          date: _date!,
          startTime: start,
          endTime: end,
          venue: _venue.text.trim(),
          capacity: int.parse(_capacity.text.trim()),
          status: EventStatus.draft,
          contactEmail: _contactEmail.text.trim().isEmpty
              ? null
              : _contactEmail.text.trim(),
          contactPhone: _contactPhone.text.trim().isEmpty
              ? null
              : _contactPhone.text.trim(),
        );
        event = await repo.create(event);
        if (_posterBytes != null) {
          final posterUrl = await repo.uploadPoster(
            eventId: event.id,
            bytes: _posterBytes!,
            contentType: 'image/${_posterExtension == 'jpg' ? 'jpeg' : _posterExtension}',
            extension: _posterExtension!,
          );
          event = event.copyWith(posterUrl: posterUrl);
          await repo.update(event);
        }
      }

      if (submit) {
        await repo.submitForReview(event.id);
        if (mounted) {
          context.showSuccess('Event submitted for review.');
        }
      } else {
        if (mounted) context.showSuccess('Draft saved.');
      }
      ref.invalidate(myEventsProvider);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) context.showError(ErrorMessages.friendly(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    if (isEdit && !_loaded) {
      return const Scaffold(body: LoadingState(message: 'Loading event…'));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit event' : 'Create event'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _title,
                label: 'Event title *',
                hint: 'e.g. Annual Tech Conference',
                validator: (v) => Validators.required(v, field: 'Title'),
              ),
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _description,
                label: 'Description *',
                hint: 'What is this event about?',
                isMultiline: true,
                validator: (v) =>
                    Validators.required(v, field: 'Description'),
              ),
              const VSpace(AppDimensions.lg),
              Text('Category *', style: AppTextStyles.label),
              const VSpace(AppDimensions.sm),
              categoriesAsync.when(
                data: (categories) => DropdownButtonFormField<String>(
                  value: _categoryId,
                  hint: const Text('Select category'),
                  items: categories
                      .map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _categoryId = v),
                ),
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => const Text('Could not load categories.'),
              ),
              const VSpace(AppDimensions.lg),
              Row(
                children: [
                  Expanded(
                    child: _pickerTile(
                      label: 'Date *',
                      value: _date == null
                          ? 'Pick date'
                          : '${_date!.day}/${_date!.month}/${_date!.year}',
                      onTap: _pickDate,
                    ),
                  ),
                  const HSpace(AppDimensions.md),
                  Expanded(
                    child: _pickerTile(
                      label: 'Start *',
                      value: _start?.format(context) ?? 'Pick time',
                      onTap: () => _pickTime(true),
                    ),
                  ),
                  const HSpace(AppDimensions.md),
                  Expanded(
                    child: _pickerTile(
                      label: 'End *',
                      value: _end?.format(context) ?? 'Pick time',
                      onTap: () => _pickTime(false),
                    ),
                  ),
                ],
              ),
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
                validator: (v) => Validators.positiveInt(v),
              ),
              const VSpace(AppDimensions.lg),
              Text('Poster (JPG/PNG/WebP, max 5 MB)',
                  style: AppTextStyles.label),
              const VSpace(AppDimensions.sm),
              AppCard(
                onTap: _pickPoster,
                child: Row(
                  children: [
                    Icon(
                      _posterBytes != null || _existingPosterUrl != null
                          ? Icons.check_circle_rounded
                          : Icons.image_outlined,
                      color: _posterBytes != null ||
                              _existingPosterUrl != null
                          ? AppColors.success
                          : AppColors.primary,
                    ),
                    const HSpace(AppDimensions.md),
                    Expanded(
                      child: Text(
                        _posterBytes != null
                            ? 'New poster selected'
                            : _existingPosterUrl != null
                                ? 'Poster uploaded'
                                : 'Tap to choose a poster',
                        style: AppTextStyles.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _contactEmail,
                label: 'Contact email (optional)',
                hint: 'organizer@example.com',
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? null : Validators.email(v),
              ),
              const VSpace(AppDimensions.lg),
              AppTextField(
                controller: _contactPhone,
                label: 'Contact phone (optional)',
                hint: '+92 300 1234567',
                keyboardType: TextInputType.phone,
              ),
              const VSpace(AppDimensions.xl),
              AppButton(
                label: 'Save draft',
                variant: AppButtonVariant.outline,
                isLoading: _submitting,
                onPressed: () => _save(submit: false),
              ),
              const VSpace(AppDimensions.sm),
              AppButton(
                label: 'Submit for review',
                icon: Icons.send_rounded,
                isLoading: _submitting,
                onPressed: () => _save(submit: true),
              ),
              const VSpace(AppDimensions.sm),
              Text(
                'Events become public only after admin approval.',
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pickerTile({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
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
