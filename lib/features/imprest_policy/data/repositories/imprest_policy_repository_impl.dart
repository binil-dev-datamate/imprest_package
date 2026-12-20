import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/core/network/json_read.dart';
import 'package:imprest_cash/features/imprest_policy/data/entities/policy_entities.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/api/policy_requests.dart';
import 'package:imprest_cash/features/imprest_policy/domain/repositories/imprest_policy_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ImprestPolicyRepository)
class ImprestPolicyRepositoryImpl implements ImprestPolicyRepository {
  ImprestPolicyRepositoryImpl(this._api);

  final ImprestApiClient _api;

  @override
  Future<Either<Failure, PoolPolicy>> getPolicy(int poolId) =>
      guardImprestCall(() async => PoolPolicy.fromJson(readMap(await _api.get(ImprestEndpoints.policy(poolId)))));

  @override
  Future<Either<Failure, PoolPolicy>> updatePolicy(int poolId, UpdatePolicyReq req, String idempotencyKey) =>
      guardImprestCall(() async => PoolPolicy.fromJson(
          readMap(await _api.put(ImprestEndpoints.policy(poolId), body: req.toJson(), idempotencyKey: idempotencyKey))));

  @override
  Future<Either<Failure, PersonLimit>> upsertPersonLimit(int poolId, int userId, double amount, String idempotencyKey) =>
      guardImprestCall(() async => PersonLimit.fromJson(readMap(await _api.put(
            ImprestEndpoints.personLimit(poolId, userId),
            body: {'limitAmount': amount},
            idempotencyKey: idempotencyKey,
          ))));

  @override
  Future<Either<Failure, void>> deletePersonLimit(int poolId, int userId) =>
      guardImprestCall(() async => _api.delete(ImprestEndpoints.personLimit(poolId, userId)));
}
