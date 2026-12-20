import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_pool/data/model/api/pool_requests.dart';

abstract class ImprestPoolRepository {
  /// Fails with code `NO_ACTIVE_POOL` when the branch has no pool yet.
  Future<Either<Failure, PoolDetail>> getCurrentPool();
  Future<Either<Failure, PoolDetail>> createPool(CreatePoolReq req, String idempotencyKey);
  Future<Either<Failure, PoolDetail>> fundPool(int poolId, FundPoolReq req, String idempotencyKey);
  Future<Either<Failure, PoolDetail>> signFunding(int poolId, String? remarks, String idempotencyKey);
  Future<Either<Failure, List<PoolChange>>> getChanges(int poolId, {String? status});
  Future<Either<Failure, PoolChange>> createChange(int poolId, CreatePoolChangeReq req, String idempotencyKey);
  Future<Either<Failure, PoolChange>> decideChange(int poolId, int changeId, DecidePoolChangeReq req, String idempotencyKey);
}
