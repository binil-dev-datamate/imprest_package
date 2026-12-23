import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/core/network/json_read.dart';
import 'package:imprest_cash/features/imprest_attention/data/entities/attention_item.dart';
import 'package:imprest_cash/features/imprest_attention/domain/repositories/imprest_attention_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ImprestAttentionRepository)
class ImprestAttentionRepositoryImpl implements ImprestAttentionRepository {
  ImprestAttentionRepositoryImpl(this._api);

  final ImprestApiClient _api;

  @override
  Future<Either<Failure, AttentionSummary>> summary() =>
      guardImprestCall(() async => AttentionSummary.fromJson(readMap(await _api.get(ImprestEndpoints.attention))));
}
