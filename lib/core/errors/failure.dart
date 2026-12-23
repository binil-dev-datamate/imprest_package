import 'package:imprest_cash/core/api_error_type.dart';

class Failure {
  final String message;
  final ApiErrorType reason;
  final String? code;

  final Map<String, dynamic>? errorData;

  Failure(this.message, this.reason, {this.code, this.errorData});

  /// The server's error code, from the `CODE: ` prefix of the body message or its `errorCode`.
  String? get serverCode {
    final data = errorData;
    if (data == null) return null;
    final raw = data['message'];
    if (raw is String) {
      final match = _codePrefix.firstMatch(raw);
      if (match != null) return match.group(1);
    }
    final explicit = data['errorCode'];
    return explicit is String && explicit.isNotEmpty ? explicit : null;
  }
}

final _codePrefix = RegExp(r'^([A-Z]+(?:_[A-Z0-9]+)+): ');
