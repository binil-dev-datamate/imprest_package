import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_policy/data/entities/policy_entities.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/api/policy_requests.dart';

abstract class ImprestPolicyRepository {
  Future<Either<Failure, PoolPolicy>> getPolicy(int poolId);
  Future<Either<Failure, PoolPolicy>> updatePolicy(int poolId, UpdatePolicyReq req, String idempotencyKey);
  Future<Either<Failure, PersonLimit>> upsertPersonLimit(int poolId, int userId, double amount, String idempotencyKey);
  Future<Either<Failure, void>> deletePersonLimit(int poolId, int userId);
}
