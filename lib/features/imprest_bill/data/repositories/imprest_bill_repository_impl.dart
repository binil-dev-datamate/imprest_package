import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/core/network/json_read.dart';
import 'package:imprest_cash/features/imprest_bill/data/entities/bill_entities.dart';
import 'package:imprest_cash/features/imprest_bill/data/model/api/bill_requests.dart';
import 'package:imprest_cash/features/imprest_bill/domain/repositories/imprest_bill_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ImprestBillRepository)
class ImprestBillRepositoryImpl implements ImprestBillRepository {
  ImprestBillRepositoryImpl(this._api);

  final ImprestApiClient _api;

  Bill _one(dynamic data) => Bill.fromJson(readMap(data));

  @override
  Future<Either<Failure, List<Bill>>> list(int requestId) =>
      guardImprestCall(() async => readList(await _api.get(ImprestEndpoints.requestBills(requestId))).map(Bill.fromJson).toList());

  @override
  Future<Either<Failure, Bill>> submit(int requestId, SaveBillReq req, String idempotencyKey) => guardImprestCall(() async =>
      _one(await _api.post(ImprestEndpoints.requestBills(requestId), body: req.toJson(isUpdate: false), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, Bill>> update(int billId, SaveBillReq req, String idempotencyKey) => guardImprestCall(() async =>
      _one(await _api.put(ImprestEndpoints.bill(billId), body: req.toJson(isUpdate: true), idempotencyKey: idempotencyKey)));

  @override
  Future<Either<Failure, void>> delete(int billId) => guardImprestCall(() async => _api.delete(ImprestEndpoints.bill(billId)));

  @override
  Future<Either<Failure, Bill>> verify(int billId, VerifyBillReq req, String idempotencyKey) => guardImprestCall(
      () async => _one(await _api.put(ImprestEndpoints.billVerification(billId), body: req.toJson(), idempotencyKey: idempotencyKey)));
}
