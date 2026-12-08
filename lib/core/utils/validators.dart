/// Form validators (IF-UI-04, NFR-USA-02).
///
/// Every validator returns a user-facing message or null when valid.
/// Client-side validation is a UX aid only — the backend validates
/// independently (NFR-SEC-08).
class Validators {
  Validators._();

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required.';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email is required.';
    final pattern = RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');
    if (!pattern.hasMatch(v)) return 'Enter a valid email address.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required.';
    if (v.length < 8) return 'Password must be at least 8 characters.';
    if (!RegExp(r'[A-Za-z]').hasMatch(v)) {
      return 'Password must contain at least one letter.';
    }
    if (!RegExp(r'[0-9]').hasMatch(v)) {
      return 'Password must contain at least one number.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Please confirm your password.';
    if (value != password) return 'Passwords do not match.';
    return null;
  }

  static String? phone(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Phone number is required.';
    final digits = v.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'Enter a valid phone number.';
    }
    return null;
  }

  static String? minLength(String? value, int min, {String field = 'This field'}) {
    if ((value ?? '').trim().length < min) {
      return '$field must be at least $min characters.';
    }
    return null;
  }

  static String? positiveInt(String? value, {String field = 'Capacity'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$field is required.';
    final parsed = int.tryParse(v);
    if (parsed == null || parsed <= 0) {
      return '$field must be a positive whole number.';
    }
    return null;
  }

  static String? eventDate(DateTime? value, {DateTime? now}) {
    if (value == null) return 'Event date is required.';
    final today = now ?? DateTime.now();
    final day = DateTime(value.year, value.month, value.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    if (day.isBefore(todayDay)) return 'Event date cannot be in the past.';
    return null;
  }

  static String? endAfterStart(DateTime? start, DateTime? end) {
    if (start == null || end == null) return null;
    if (!end.isAfter(start)) return 'End time must be after start time.';
    return null;
  }

  static String? rejectionReason(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'A rejection reason is required.';
    if (v.length < 10) return 'Please give a reason of at least 10 characters.';
    return null;
  }

  static String? seatReason(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Please explain why more seats are needed.';
    if (v.length < 10) return 'Please give a reason of at least 10 characters.';
    return null;
  }
}
