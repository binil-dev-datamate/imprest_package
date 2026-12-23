import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';

abstract class ImprestAccessRepository {
  /// Permission names for the signed-in user (`GET /api/v1/auth/users/permissions`).
  Future<Either<Failure, List<String>>> permissions();
}
