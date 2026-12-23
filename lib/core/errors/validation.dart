import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/api_error_type.dart';
import 'package:imprest_cash/core/errors/exceptions.dart';
import 'package:imprest_cash/core/errors/failure.dart';

const clientValidationCode = 'CLIENT_VALIDATION';

/// Runs [check] (which throws [ValidationException]) before [run]; a failed
/// check becomes a validation [Failure] and nothing is sent.
Future<Either<Failure, T>> validateThen<T>(void Function() check, Future<Either<Failure, T>> Function() run) async {
  try {
    check();
  } on ValidationException catch (e) {
    return Left(Failure(e.message, ApiErrorType.validationError, code: clientValidationCode));
  }
  return run();
}

extension FailureKind on Failure {
  /// Validation and business-rule failures the user can fix (shown as an alert).
  bool get isUserFixable =>
      reason == ApiErrorType.validationError || reason == ApiErrorType.badRequest || reason == ApiErrorType.conflict;

  /// Whether the server answered (so an idempotency key can be dropped).
  bool get serverAnswered =>
      reason != ApiErrorType.networkError && reason != ApiErrorType.timeout && reason != ApiErrorType.cancelled;
}
