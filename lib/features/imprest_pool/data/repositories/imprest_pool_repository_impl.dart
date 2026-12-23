import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/core/network/json_read.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_pool/data/model/api/pool_requests.dart';
import 'package:imprest_cash/features/imprest_pool/domain/repositories/imprest_pool_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ImprestPoolRepository)
class ImprestPoolRepositoryImpl implements ImprestPoolRepository {
  ImprestPoolRepositoryImpl(this._api);

  final ImprestApiClient _api;

  PoolDetail _pool(dynamic data) => PoolDetail.fromJson(readMap(data));
  PoolChange _change(dynamic data) => PoolChange.fromJson(readMap(data));

  @override
  Future<Either<Failure, PoolDetail>> getCurrentPool() =>
      guardImprestCall(() async => _pool(await _api.get(ImprestEndpoints.currentPool)));

  @override
  Future<Either<Failure, PoolDetail>> createPool(CreatePoolReq req, String idempotencyKey) => guardImprestCall(
      () async => _pool(await _api.post(ImprestEndpoints.pools, body: req.toJson(), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, PoolDetail>> fundPool(int poolId, FundPoolReq req, String idempotencyKey) => guardImprestCall(
      () async => _pool(await _api.post(ImprestEndpoints.funding(poolId), body: req.toJson(), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, PoolDetail>> signFunding(int poolId, String? remarks, String idempotencyKey) =>
      guardImprestCall(() async => _pool(await _api.put(
            ImprestEndpoints.fundingSignature(poolId),
            body: {if (remarks?.trim().isNotEmpty ?? false) 'remarks': remarks!.trim()},
            idempotencyKey: idempotencyKey,
          )));

  @override
  Future<Either<Failure, List<PoolChange>>> getChanges(int poolId, {String? status}) => guardImprestCall(() async =>
      readList(await _api.get(ImprestEndpoints.changes(poolId), query: {'status': status})).map(PoolChange.fromJson).toList());

  @override
  Future<Either<Failure, PoolChange>> createChange(int poolId, CreatePoolChangeReq req, String idempotencyKey) =>
      guardImprestCall(() async =>
          _change(await _api.post(ImprestEndpoints.changes(poolId), body: req.toJson(), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, PoolChange>> decideChange(int poolId, int changeId, DecidePoolChangeReq req, String idempotencyKey) =>
      guardImprestCall(() async => _change(await _api.put(
            ImprestEndpoints.changeDecision(poolId, changeId),
            body: req.toJson(),
            idempotencyKey: idempotencyKey,
          )));
}
