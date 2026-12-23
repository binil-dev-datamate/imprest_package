import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_recoup/data/entities/recoup_entities.dart';
import 'package:imprest_cash/features/imprest_recoup/data/model/api/recoup_requests.dart';

abstract class ImprestRecoupRepository {
  Future<Either<Failure, List<Recoup>>> list(int poolId);
  Future<Either<Failure, Recoup>> get(int recoupId);
  Future<Either<Failure, Recoup>> create(int poolId, CreateRecoupReq req, String idempotencyKey);
  Future<Either<Failure, Recoup>> cancel(int recoupId, String reason, String idempotencyKey);
}
