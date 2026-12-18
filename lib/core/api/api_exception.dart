/// Thrown by ApiClient for every failure. [status] 0 means "no response"
/// (network problem or timeout). [message] is safe to show to the user.
class ApiException implements Exception {
  const ApiException(this.status, this.message);

  final int status;
  final String message;

  bool get isNetwork => status == 0;

  @override
  String toString() => message;
}

/// Text that is safe to show for ANY error. An ApiException already carries a
/// readable message. Anything else is a bug or an unexpected failure, and its
/// technical text must never reach the screen.
String friendlyError(Object error) => error is ApiException
    ? error.message
    : 'Something went wrong. Try again.';
