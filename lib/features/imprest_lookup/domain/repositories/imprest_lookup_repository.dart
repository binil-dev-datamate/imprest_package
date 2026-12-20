import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';

enum LookupKind { assetAccounts, expenseAccounts, books, costCentres, instruments, users }

abstract class ImprestLookupRepository {
  Future<Either<Failure, List<LookupItem>>> fetch(LookupKind kind);
}
