import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/core/network/json_read.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/features/imprest_request/data/model/api/request_requests.dart';
import 'package:imprest_cash/features/imprest_request/domain/repositories/imprest_request_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ImprestRequestRepository)
class ImprestRequestRepositoryImpl implements ImprestRequestRepository {
  ImprestRequestRepositoryImpl(this._api);

  final ImprestApiClient _api;

  RequestDetail _one(dynamic data) => RequestDetail.fromJson(readMap(data));
  List<RequestDetail> _many(dynamic data) => readList(data).map(RequestDetail.fromJson).toList();

  @override
  Future<Either<Failure, RequestDetail>> create(CreateRequestReq req, String idempotencyKey) => guardImprestCall(
      () async => _one(await _api.post(ImprestEndpoints.requests, body: req.toJson(), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, List<RequestDetail>>> mine({String? status}) =>
      guardImprestCall(() async => _many(await _api.get(ImprestEndpoints.myRequests, query: {'status': status})));

  @override
  Future<Either<Failure, List<RequestDetail>>> all({String? status, int? requesterUserId, int? poolId}) => guardImprestCall(
      () async => _many(await _api.get(ImprestEndpoints.requests,
          query: {'status': status, 'requesterUserId': requesterUserId, 'poolId': poolId})));

  @override
  Future<Either<Failure, RequestDetail>> get(int requestId) =>
      guardImprestCall(() async => _one(await _api.get(ImprestEndpoints.request(requestId))));

  @override
  Future<Either<Failure, RequestDetail>> cancel(int requestId, String? reason, String idempotencyKey) => guardImprestCall(
      () async => _one(await _api.delete(ImprestEndpoints.request(requestId), body: remarksBody(reason, key: 'reason'), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, RequestDetail>> issue(int requestId, String? remarks, String idempotencyKey) => guardImprestCall(
      () async => _one(await _api.post(ImprestEndpoints.issue(requestId), body: remarksBody(remarks), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, RequestDetail>> recordReceipt(int requestId, String? remarks, String idempotencyKey) => guardImprestCall(
      () async => _one(await _api.put(ImprestEndpoints.receipt(requestId), body: remarksBody(remarks), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, RequestDetail>> close(int requestId, double cashReturned, String? remarks, String idempotencyKey) =>
      guardImprestCall(() async => _one(await _api.put(ImprestEndpoints.closure(requestId),
          body: closureBody(cashReturned, remarks), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, RequestDetail>> settleDues(int requestId, double amountPaid, String? remarks, String idempotencyKey) =>
      guardImprestCall(() async => _one(await _api.put(ImprestEndpoints.settleDues(requestId),
          body: settleDuesBody(amountPaid, remarks), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, RequestDetail>> signCoveringNote(int requestId, String? remarks, String idempotencyKey) =>
      guardImprestCall(() async => _one(
          await _api.put(ImprestEndpoints.coveringNote(requestId), body: remarksBody(remarks), idempotencyKey: idempotencyKey)));
}
