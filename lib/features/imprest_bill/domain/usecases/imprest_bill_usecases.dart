import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/features/imprest_bill/data/entities/bill_entities.dart';
import 'package:imprest_cash/features/imprest_bill/data/model/api/bill_requests.dart';
import 'package:imprest_cash/features/imprest_bill/data/model/validators/bill_validators.dart';
import 'package:imprest_cash/features/imprest_bill/domain/repositories/imprest_bill_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ImprestBillUsecases {
  ImprestBillUsecases(this._repository);

  final ImprestBillRepository _repository;

  Future<Either<Failure, List<Bill>>> list(int requestId) => _repository.list(requestId);

  Future<Either<Failure, Bill>> save({required int requestId, Bill? existing, required SaveBillReq req, DateTime? issuedDate, required String key}) =>
      validateThen(
        () => BillValidators.save(req, issuedDate: issuedDate, isUpdate: existing != null),
        () => existing == null ? _repository.submit(requestId, req, key) : _repository.update(existing.id, req, key),
      );

  Future<Either<Failure, void>> delete(int billId) => _repository.delete(billId);

  Future<Either<Failure, Bill>> verify(Bill bill, VerifyBillReq req, Set<int> allowedAccountIds, String key) =>
      validateThen(() => BillValidators.verify(bill, req, allowedAccountIds), () => _repository.verify(bill.id, req, key));
}
