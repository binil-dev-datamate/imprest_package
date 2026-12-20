import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_access/domain/usecases/imprest_access_usecases.dart';
import 'package:injectable/injectable.dart';

part 'imprest_access_state.dart';

/// Loads the signed-in user's Imprest permissions (IMP-00). Menus and
/// actions are hidden from this; the server checks every call again.
@injectable
class ImprestAccessCubit extends Cubit<ImprestAccessState> {
  ImprestAccessCubit(this._usecases) : super(AccessInitial());

  final ImprestAccessUsecases _usecases;

  Future<void> load() async {
    emit(AccessLoading());
    final result = await _usecases.loadPermissions();
    result.fold((f) => emit(AccessFailure(f)), (names) => emit(AccessReady(names)));
  }
}
