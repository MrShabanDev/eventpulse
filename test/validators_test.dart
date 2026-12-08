import 'package:eventpulse/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.email', () {
    test('accepts a valid email', () {
      expect(Validators.email('user@example.com'), isNull);
    });

    test('rejects empty and malformed emails', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
    });
  });

  group('Validators.password', () {
    test('accepts a strong password', () {
      expect(Validators.password('Passw0rd'), isNull);
    });

    test('rejects short, letter-only and digit-only passwords', () {
      expect(Validators.password('short1'), isNotNull);
      expect(Validators.password('onlyletters'), isNotNull);
      expect(Validators.password('12345678'), isNotNull);
    });
  });

  group('Validators.positiveInt', () {
    test('accepts positive integers', () {
      expect(Validators.positiveInt('100'), isNull);
    });

    test('rejects zero, negatives and non-numbers', () {
      expect(Validators.positiveInt('0'), isNotNull);
      expect(Validators.positiveInt('-5'), isNotNull);
      expect(Validators.positiveInt('abc'), isNotNull);
    });
  });

  group('Validators.endAfterStart', () {
    test('rejects end before start', () {
      expect(
        Validators.endAfterStart(
          DateTime(2026, 12, 10, 12),
          DateTime(2026, 12, 10, 10),
        ),
        isNotNull,
      );
    });

    test('accepts end after start', () {
      expect(
        Validators.endAfterStart(
          DateTime(2026, 12, 10, 10),
          DateTime(2026, 12, 10, 12),
        ),
        isNull,
      );
    });
  });

  group('Validators.rejectionReason', () {
    test('requires at least 10 characters', () {
      expect(Validators.rejectionReason('short'), isNotNull);
      expect(Validators.rejectionReason('Please add a venue address'), isNull);
    });
  });
}
