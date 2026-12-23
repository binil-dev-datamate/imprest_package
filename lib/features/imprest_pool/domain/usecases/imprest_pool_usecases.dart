import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_pool/data/model/api/pool_requests.dart';
import 'package:imprest_cash/features/imprest_pool/data/model/validators/pool_validators.dart';
import 'package:imprest_cash/features/imprest_pool/domain/repositories/imprest_pool_repository.dart';
import 'package:injectable/injectable.dart';

const noActivePoolCode = 'NO_ACTIVE_POOL';

@injectable
class ImprestPoolUsecases {
  ImprestPoolUsecases(this._repository);

  final ImprestPoolRepository _repository;

  Future<Either<Failure, PoolDetail>> getCurrentPool() => _repository.getCurrentPool();

  Future<Either<Failure, PoolDetail>> createPool(CreatePoolReq req, String key) => validateThen(
        () => PoolValidators.createPool(
          name: req.name,
          fixedAmount: req.fixedAmount,
          custodianUserId: req.custodianUserId,
          advanceAccountId: req.advanceAccountId,
          fundingBookId: req.fundingBookId,
          refillBookId: req.refillBookId,
          expenseAccountIds: req.allowedExpenseAccountIds,
        ),
        () => _repository.createPool(req, key),
      );

  Future<Either<Failure, PoolDetail>> fundPool(PoolDetail pool, FundPoolReq req, String key) => validateThen(
        () => PoolValidators.instrument(pool.fundingBookType, req.instrument),
        () => _repository.fundPool(pool.id, req, key),
      );

  Future<Either<Failure, PoolDetail>> signFunding(int poolId, String? remarks, String key) =>
      _repository.signFunding(poolId, remarks, key);

  Future<Either<Failure, List<PoolChange>>> getChanges(int poolId, {PoolChangeStatus? status}) =>
      _repository.getChanges(poolId, status: status?.wire);

  Future<Either<Failure, PoolChange>> createChange(PoolDetail pool, PoolChangeType type, double? newAmount, String reason, String key) =>
      validateThen(
        () => PoolValidators.change(type: type, fixedAmount: pool.fixedAmount, newAmount: newAmount, reason: reason),
        () => _repository.createChange(
          pool.id,
          CreatePoolChangeReq(changeType: type.wire, newAmount: type == PoolChangeType.close ? 0 : newAmount!, reason: reason),
          key,
        ),
      );

  Future<Either<Failure, PoolChange>> approveChange(PoolDetail pool, PoolChange change, DateTime? effectiveDate, InstrumentInput instrument, String key) {
    // Instrument may already be on the change request; only check what will be sent.
    final merged = InstrumentInput(
      instrumentId: instrument.instrumentId ?? change.instrumentId,
      instrumentNumber: (instrument.instrumentNumber?.trim().isNotEmpty ?? false) ? instrument.instrumentNumber : change.instrumentNumber,
      instrumentDate: instrument.instrumentDate ?? change.instrumentDate,
    );
    return validateThen(
      () => PoolValidators.instrument(pool.fundingBookType, merged),
      () => _repository.decideChange(pool.id, change.id, DecidePoolChangeReq.approve(effectiveDate: effectiveDate, instrument: merged), key),
    );
  }

  Future<Either<Failure, PoolChange>> rejectChange(int poolId, int changeId, String reason, String key) => validateThen(
        () => PoolValidators.rejectionReason(reason),
        () => _repository.decideChange(poolId, changeId, DecidePoolChangeReq.reject(reason), key),
      );
}
