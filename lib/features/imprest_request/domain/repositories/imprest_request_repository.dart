import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/features/imprest_request/data/model/api/request_requests.dart';

abstract class ImprestRequestRepository {
  Future<Either<Failure, RequestDetail>> create(CreateRequestReq req, String idempotencyKey);
  Future<Either<Failure, List<RequestDetail>>> mine({String? status});
  Future<Either<Failure, List<RequestDetail>>> all({String? status, int? requesterUserId, int? poolId});
  Future<Either<Failure, RequestDetail>> get(int requestId);
  Future<Either<Failure, RequestDetail>> cancel(int requestId, String? reason, String idempotencyKey);
  Future<Either<Failure, RequestDetail>> issue(int requestId, String? remarks, String idempotencyKey);
  Future<Either<Failure, RequestDetail>> recordReceipt(int requestId, String? remarks, String idempotencyKey);
  Future<Either<Failure, RequestDetail>> close(int requestId, double cashReturned, String? remarks, String idempotencyKey);
  Future<Either<Failure, RequestDetail>> settleDues(int requestId, double amountPaid, String? remarks, String idempotencyKey);
  Future<Either<Failure, RequestDetail>> signCoveringNote(int requestId, String? remarks, String idempotencyKey);
}
