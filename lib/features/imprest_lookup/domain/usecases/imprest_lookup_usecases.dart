import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:injectable/injectable.dart';

/// Loaded lists for one screen.
typedef LookupSet = Map<LookupKind, List<LookupItem>>;

@injectable
class ImprestLookupUsecases {
  ImprestLookupUsecases(this._repository);

  final ImprestLookupRepository _repository;

  Future<Either<Failure, List<LookupItem>>> fetch(LookupKind kind) => _repository.fetch(kind);

  /// Loads several lists; fails on the first failure.
  Future<Either<Failure, LookupSet>> fetchAll(List<LookupKind> kinds) async {
    final results = await Future.wait(kinds.map(_repository.fetch));
    final set = <LookupKind, List<LookupItem>>{};
    for (var i = 0; i < kinds.length; i++) {
      final failure = results[i].fold((f) => f, (items) {
        set[kinds[i]] = items;
        return null;
      });
      if (failure != null) return Left(failure);
    }
    return Right(set);
  }
}
