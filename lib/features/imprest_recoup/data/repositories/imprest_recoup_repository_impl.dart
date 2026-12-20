import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/core/network/json_read.dart';
import 'package:imprest_cash/features/imprest_recoup/data/entities/recoup_entities.dart';
import 'package:imprest_cash/features/imprest_recoup/data/model/api/recoup_requests.dart';
import 'package:imprest_cash/features/imprest_recoup/domain/repositories/imprest_recoup_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ImprestRecoupRepository)
class ImprestRecoupRepositoryImpl implements ImprestRecoupRepository {
  ImprestRecoupRepositoryImpl(this._api);

  final ImprestApiClient _api;

  Recoup _one(dynamic data) => Recoup.fromJson(readMap(data));

  @override
  Future<Either<Failure, List<Recoup>>> list(int poolId) =>
      guardImprestCall(() async => readList(await _api.get(ImprestEndpoints.poolRecoups(poolId))).map(Recoup.fromJson).toList());

  @override
  Future<Either<Failure, Recoup>> get(int recoupId) => guardImprestCall(() async => _one(await _api.get(ImprestEndpoints.recoup(recoupId))));

  @override
  Future<Either<Failure, Recoup>> create(int poolId, CreateRecoupReq req, String idempotencyKey) => guardImprestCall(
      () async => _one(await _api.post(ImprestEndpoints.poolRecoups(poolId), body: req.toJson(), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, Recoup>> cancel(int recoupId, String reason, String idempotencyKey) => guardImprestCall(() async =>
      _one(await _api.post(ImprestEndpoints.cancelRecoup(recoupId), body: {'reason': reason.trim()}, idempotencyKey: idempotencyKey)));
}
