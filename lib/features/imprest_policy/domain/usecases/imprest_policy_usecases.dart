import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/features/imprest_policy/data/entities/policy_entities.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/api/policy_requests.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/validators/policy_validators.dart';
import 'package:imprest_cash/features/imprest_policy/domain/repositories/imprest_policy_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ImprestPolicyUsecases {
  ImprestPolicyUsecases(this._repository);

  final ImprestPolicyRepository _repository;

  Future<Either<Failure, PoolPolicy>> getPolicy(int poolId) => _repository.getPolicy(poolId);

  Future<Either<Failure, PoolPolicy>> updatePolicy(int poolId, UpdatePolicyReq req, String key) =>
      validateThen(() => PolicyValidators.update(req), () => _repository.updatePolicy(poolId, req, key));

  Future<Either<Failure, PersonLimit>> setPersonLimit(int poolId, int userId, double? amount, String key) =>
      validateThen(() => PolicyValidators.personLimit(amount), () => _repository.upsertPersonLimit(poolId, userId, amount!, key));

  Future<Either<Failure, void>> removePersonLimit(int poolId, int userId) => _repository.deletePersonLimit(poolId, userId);
}
