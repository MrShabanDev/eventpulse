/// Lightweight Result type so repositories return explicit success/failure
/// instead of throwing raw exceptions into UI code.
sealed class Result<T> {
  const Result();
}

class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

class Failure<T> extends Result<T> {
  const Failure(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => 'Failure($code): $message';
}

/// Maps common backend/network failures to user-facing messages (Section 10).
class ErrorMessages {
  ErrorMessages._();

  static String friendly(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('socketexception') ||
        text.contains('connection') ||
        text.contains('network') ||
        text.contains('timeout')) {
      return 'Connection problem. If you submitted a request, check its status before trying again.';
    }
    if (text.contains('jwt') || text.contains('auth')) {
      return 'Your session has expired. Please sign in again.';
    }
    if (text.contains('permission') || text.contains('denied')) {
      return 'You do not have permission to perform this action.';
    }
    if (text.contains('already registered') ||
        text.contains('duplicate')) {
      return 'You are already registered for this event.';
    }
    if (text.contains('full') || text.contains('capacity')) {
      return 'This event is full and registration is closed.';
    }
    return 'Something went wrong. Please try again.';
  }
}
