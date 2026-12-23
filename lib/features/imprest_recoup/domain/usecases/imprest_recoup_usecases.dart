import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_recoup/data/entities/recoup_entities.dart';
import 'package:imprest_cash/features/imprest_recoup/data/model/api/recoup_requests.dart';
import 'package:imprest_cash/features/imprest_recoup/data/model/validators/recoup_validators.dart';
import 'package:imprest_cash/features/imprest_recoup/domain/repositories/imprest_recoup_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ImprestRecoupUsecases {
  ImprestRecoupUsecases(this._repository);

  final ImprestRecoupRepository _repository;

  Future<Either<Failure, List<Recoup>>> list(int poolId) => _repository.list(poolId);

  Future<Either<Failure, Recoup>> get(int id) => _repository.get(id);

  Future<Either<Failure, Recoup>> create(int poolId, CreateRecoupReq req, BookType bookType, int eligibleCount, String key,
          {DateTime? earliestDate}) =>
      validateThen(
        () => RecoupValidators.create(req, bookType: bookType, eligibleCount: eligibleCount, earliestDate: earliestDate),
        () => _repository.create(poolId, req, key),
      );

  Future<Either<Failure, Recoup>> cancel(int id, String reason, String key) =>
      validateThen(() => RecoupValidators.cancel(reason), () => _repository.cancel(id, reason, key));
}
