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
