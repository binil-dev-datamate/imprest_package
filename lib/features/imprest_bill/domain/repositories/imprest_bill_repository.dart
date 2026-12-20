import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_bill/data/entities/bill_entities.dart';
import 'package:imprest_cash/features/imprest_bill/data/model/api/bill_requests.dart';

abstract class ImprestBillRepository {
  Future<Either<Failure, List<Bill>>> list(int requestId);
  Future<Either<Failure, Bill>> submit(int requestId, SaveBillReq req, String idempotencyKey);
  Future<Either<Failure, Bill>> update(int billId, SaveBillReq req, String idempotencyKey);
  Future<Either<Failure, void>> delete(int billId);
  Future<Either<Failure, Bill>> verify(int billId, VerifyBillReq req, String idempotencyKey);
}
