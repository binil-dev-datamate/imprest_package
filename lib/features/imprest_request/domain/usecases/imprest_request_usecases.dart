import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/features/imprest_request/data/model/api/request_requests.dart';
import 'package:imprest_cash/features/imprest_request/data/model/request_list_mode.dart';
import 'package:imprest_cash/features/imprest_request/data/model/validators/request_validators.dart';
import 'package:imprest_cash/features/imprest_request/domain/repositories/imprest_request_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ImprestRequestUsecases {
  ImprestRequestUsecases(this._repository);

  final ImprestRequestRepository _repository;

  Future<Either<Failure, RequestDetail>> create(CreateRequestReq req, String key) =>
      validateThen(() => RequestValidators.create(req), () => _repository.create(req, key));

  /// Loads the list for [mode]; queues are filtered on the server by status
  /// and, where the contract has no filter, on the client.
  Future<Either<Failure, List<RequestDetail>>> list(RequestListMode mode, {RequestStatus? status}) async {
    final effective = mode.fixedStatus ?? status;
    final result = mode == RequestListMode.mine
        ? await _repository.mine(status: effective?.wire)
        : await _repository.all(status: effective?.wire);
    return result.map((items) => switch (mode) {
          RequestListMode.duesToCollect => items.where((r) => r.hasDues).toList(),
          RequestListMode.coveringNotes => items.where((r) => !r.hasDues).toList(),
          _ => items,
        });
  }

  Future<Either<Failure, List<RequestDetail>>> byStatus(RequestStatus status) => _repository.all(status: status.wire);

  Future<Either<Failure, RequestDetail>> get(int id) => _repository.get(id);

  Future<Either<Failure, RequestDetail>> cancel(int id, String? reason, String key) => _repository.cancel(id, reason, key);

  Future<Either<Failure, RequestDetail>> issue(int id, String? remarks, String key) => _repository.issue(id, remarks, key);

  Future<Either<Failure, RequestDetail>> recordReceipt(int id, String? remarks, String key) =>
      _repository.recordReceipt(id, remarks, key);

  Future<Either<Failure, RequestDetail>> close(RequestDetail r, double verifiedBills, double? cashReturned, String? remarks, String key) =>
      validateThen(() => RequestValidators.closure(r, verifiedBills, cashReturned), () => _repository.close(r.id, cashReturned!, remarks, key));

  Future<Either<Failure, RequestDetail>> settleDues(RequestDetail r, double? amount, String? remarks, String key) =>
      validateThen(() => RequestValidators.settleDues(r, amount), () => _repository.settleDues(r.id, amount!, remarks, key));

  Future<Either<Failure, RequestDetail>> signCoveringNote(int id, String? remarks, String key) =>
      _repository.signCoveringNote(id, remarks, key);
}
