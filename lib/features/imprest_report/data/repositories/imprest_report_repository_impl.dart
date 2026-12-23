import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/core/network/json_read.dart';
import 'package:imprest_cash/features/imprest_report/data/entities/report_entities.dart';
import 'package:imprest_cash/features/imprest_report/data/model/api/audit_query.dart';
import 'package:imprest_cash/features/imprest_report/domain/repositories/imprest_report_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ImprestReportRepository)
class ImprestReportRepositoryImpl implements ImprestReportRepository {
  ImprestReportRepositoryImpl(this._api);

  final ImprestApiClient _api;

  @override
  Future<Either<Failure, PoolStatement>> statement(int poolId, {DateTime? from, DateTime? to}) => guardImprestCall(() async =>
      PoolStatement.fromJson(readMap(await _api.get(ImprestEndpoints.statement(poolId), query: {'fromDate': from, 'toDate': to}))));

  @override
  Future<Either<Failure, PoolRegister>> register(int poolId, {String? status, int? requesterUserId, DateTime? from, DateTime? to}) =>
      guardImprestCall(() async => PoolRegister.fromJson(readMap(await _api.get(ImprestEndpoints.register(poolId),
          query: {'status': status, 'requesterUserId': requesterUserId, 'fromDate': from, 'toDate': to}))));

  @override
  Future<Either<Failure, AuditPage>> audit(int poolId, AuditQuery query) => guardImprestCall(
      () async => AuditPage.fromJson(readMap(await _api.get(ImprestEndpoints.audit(poolId), query: query.toQuery()))));
}
