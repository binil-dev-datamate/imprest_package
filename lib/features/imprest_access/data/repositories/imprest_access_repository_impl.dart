import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/core/network/json_read.dart';
import 'package:imprest_cash/features/imprest_access/domain/repositories/imprest_access_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ImprestAccessRepository)
class ImprestAccessRepositoryImpl implements ImprestAccessRepository {
  ImprestAccessRepositoryImpl(this._api);

  final ImprestApiClient _api;

  @override
  Future<Either<Failure, List<String>>> permissions() => guardImprestCall(() async {
        final data = readMap(await _api.get(ImprestEndpoints.userPermissions));
        final list = data['permissions'];
        return list is List ? list.map((e) => e.toString()).toList() : <String>[];
      });
}
