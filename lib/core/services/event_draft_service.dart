import 'dart:typed_data';

import '../../models/app_event.dart';
import '../../models/enums.dart';
import '../../repositories/event_repository.dart';

/// Result of an event draft save. An uncertain submission can be reconciled
/// without issuing another create or changing an event that's in review.
enum EventDraftSaveResult { saved, submitted, alreadySubmitted }

class EventNotEditableException implements Exception {
  const EventNotEditableException(this.message);
  final String message;
}

/// A form owns one client-generated event ID for its entire lifetime. Before
/// every save we look up that ID, so a retry after a lost create response,
/// poster upload failure, or lost update response reuses the same draft.
/// This does not make storage, the row update and review one transaction;
/// if the user leaves the form they must check My events before starting over.
class EventDraftService {
  EventDraftService(this._repository);
  final EventRepository _repository;

  Future<EventDraftSaveResult> save({
    required AppEvent draft,
    required bool isNew,
    required bool submit,
    bool reviewMayHaveCompleted = false,
    Uint8List? posterBytes,
    String? posterExtension,
    void Function()? onReviewAttempt,
  }) async {
    var current = await _repository.findByIdForSave(draft.id);
    if (current == null) {
      if (!isNew) {
        throw const EventNotEditableException(
          'This event could not be found. Return to My events and try again.',
        );
      }
      current = await _repository.create(draft);
    }
    if (current.organizerId != draft.organizerId) {
      throw const EventNotEditableException(
        'This event cannot be edited from this account.',
      );
    }
    // If a previously rejected event is still rejected after a lost response,
    // it is impossible to distinguish an uncommitted request from a second
    // rejection. Do not blindly resubmit; let the user inspect it first.
    if (submit && reviewMayHaveCompleted && current.status == EventStatus.rejected) {
      if (draft.status == EventStatus.draft) {
        return EventDraftSaveResult.alreadySubmitted;
      }
      throw const EventNotEditableException(
        'The last submission could not be confirmed. Check this event in My events before submitting again.',
      );
    }
    if (current.status != EventStatus.draft &&
        current.status != EventStatus.rejected) {
      if (submit && reviewMayHaveCompleted) {
        return EventDraftSaveResult.alreadySubmitted;
      }
      throw const EventNotEditableException(
        'This event is no longer editable. Check its status in My events.',
      );
    }

    var updated = current.copyWith(
      title: draft.title,
      description: draft.description,
      categoryId: draft.categoryId,
      date: draft.date,
      startTime: draft.startTime,
      endTime: draft.endTime,
      venue: draft.venue,
      capacity: draft.capacity,
      contactEmail: draft.contactEmail,
      contactPhone: draft.contactPhone,
      clearContactEmail: draft.contactEmail == null,
      clearContactPhone: draft.contactPhone == null,
    );
    if (posterBytes != null) {
      if (posterExtension == null) {
        throw ArgumentError('A poster extension is required.');
      }
      final contentType =
          'image/${posterExtension == 'jpg' ? 'jpeg' : posterExtension}';
      final path = await _repository.uploadPoster(
        eventId: updated.id,
        bytes: posterBytes,
        contentType: contentType,
        extension: posterExtension,
      );
      updated = updated.copyWith(posterUrl: path);
    }
    await _repository.update(updated);
    if (!submit) return EventDraftSaveResult.saved;

    onReviewAttempt?.call();
    await _repository.submitForReview(updated.id);
    return EventDraftSaveResult.submitted;
  }
}
