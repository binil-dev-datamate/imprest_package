abstract class AppException implements Exception {
  final String message;

  AppException(this.message);
}

/// Thrown by validators; the Cubit shows [message] as an alert.
class ValidationException extends AppException {
  ValidationException(super.message);
}
