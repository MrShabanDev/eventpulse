import 'dart:typed_data';

import 'package:eventpulse/core/services/event_draft_service.dart';
import 'package:eventpulse/models/app_event.dart';
import 'package:eventpulse/models/enums.dart';
import 'package:eventpulse/repositories/event_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryEvents extends EventRepository {
  final rows = <String, AppEvent>{};
  int creates = 0;
  int updates = 0;
  int submissions = 0;
  bool loseCreateResponse = false;
  bool failUpload = false;
  bool loseSubmitResponse = false;

  @override
  Future<AppEvent?> findByIdForSave(String eventId) async => rows[eventId];

  @override
  Future<AppEvent> create(AppEvent event) async {
    creates++;
    rows[event.id] = event;
    if (loseCreateResponse) {
      loseCreateResponse = false;
      throw StateError('create response lost');
    }
    return event;
  }

  @override
  Future<void> update(AppEvent event) async {
    updates++;
    rows[event.id] = event;
  }

  @override
  Future<String> uploadPoster({
    required String eventId,
    required Uint8List bytes,
    required String contentType,
    required String extension,
  }) async {
    if (failUpload) {
      failUpload = false;
      throw StateError('upload failed');
    }
    return '$eventId/poster.$extension';
  }

  @override
  Future<void> submitForReview(String eventId) async {
    submissions++;
    rows[eventId] = rows[eventId]!.copyWith(status: EventStatus.pendingReview);
    if (loseSubmitResponse) {
      loseSubmitResponse = false;
      throw StateError('submission response lost');
    }
  }
}

AppEvent _draft({EventStatus status = EventStatus.draft, String? email}) => AppEvent(
  id: 'a-stable-draft-id',
  organizerId: 'organizer',
  title: 'Test event',
  description: 'A complete description',
  categoryId: 'category',
  date: DateTime(2030, 1, 2),
  startTime: DateTime(2030, 1, 2, 10),
  endTime: DateTime(2030, 1, 2, 12),
  venue: 'Hall',
  capacity: 100,
  status: status,
  contactEmail: email,
);

void main() {
  test('retries a lost create response without creating a duplicate', () async {
    final repo = _MemoryEvents()..loseCreateResponse = true;
    final service = EventDraftService(repo);
    await expectLater(
      service.save(draft: _draft(), isNew: true, submit: false),
      throwsStateError,
    );
    final result = await service.save(draft: _draft(), isNew: true, submit: false);
    expect(result, EventDraftSaveResult.saved);
    expect(repo.creates, 1);
    expect(repo.rows.length, 1);
  });

  test('a poster failure keeps the same draft for retry', () async {
    final repo = _MemoryEvents()..failUpload = true;
    final service = EventDraftService(repo);
    final bytes = Uint8List.fromList([1, 2, 3]);
    Future<EventDraftSaveResult> save() => service.save(
      draft: _draft(), isNew: true, submit: false,
      posterBytes: bytes, posterExtension: 'png',
    );
    await expectLater(save(), throwsStateError);
    expect(await save(), EventDraftSaveResult.saved);
    expect(repo.creates, 1);
    expect(repo.rows.values.single.posterUrl, 'a-stable-draft-id/poster.png');
  });

  test('a lost submit response is reconciled instead of submitting twice', () async {
    final repo = _MemoryEvents()..loseSubmitResponse = true;
    final service = EventDraftService(repo);
    var attempted = false;
    await expectLater(service.save(
      draft: _draft(), isNew: true, submit: true,
      onReviewAttempt: () => attempted = true,
    ), throwsStateError);
    expect(attempted, isTrue);
    final result = await service.save(
      draft: _draft(), isNew: true, submit: true,
      reviewMayHaveCompleted: attempted,
    );
    expect(result, EventDraftSaveResult.alreadySubmitted);
    expect(repo.creates, 1);
    expect(repo.submissions, 1);
  });

  test('an uncertain resubmission of an already rejected event is not repeated', () async {
    final repo = _MemoryEvents();
    final event = _draft(status: EventStatus.rejected);
    repo.rows[event.id] = event;
    await expectLater(EventDraftService(repo).save(
      draft: event, isNew: false, submit: true, reviewMayHaveCompleted: true,
    ), throwsA(isA<EventNotEditableException>()));
    expect(repo.submissions, 0);
  });

  test('editing can clear optional contact information', () async {
    final repo = _MemoryEvents();
    final event = _draft(email: 'old@example.test');
    repo.rows[event.id] = event;
    await EventDraftService(repo).save(draft: _draft(), isNew: false, submit: false);
    expect(repo.rows[event.id]!.contactEmail, isNull);
  });

  test('a missing edit is not recreated as a new event', () async {
    final repo = _MemoryEvents();
    await expectLater(EventDraftService(repo).save(
      draft: _draft(), isNew: false, submit: false,
    ), throwsA(isA<EventNotEditableException>()));
    expect(repo.creates, 0);
  });
}
