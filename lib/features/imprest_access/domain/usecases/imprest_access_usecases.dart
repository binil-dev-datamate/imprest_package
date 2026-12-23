import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/features/imprest_access/domain/repositories/imprest_access_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ImprestAccessUsecases {
  ImprestAccessUsecases(this._repository);

  final ImprestAccessRepository _repository;

  /// Loads the user's permissions into [ImprestPermissionManager].
  Future<Either<Failure, Set<String>>> loadPermissions() async {
    final result = await _repository.permissions();
    return result.map((names) {
      ImprestPermissionManager.load(names);
      return ImprestPermissionManager.grantedNames;
    });
  }
}
