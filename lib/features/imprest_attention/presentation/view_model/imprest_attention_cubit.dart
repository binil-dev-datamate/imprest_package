import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/features/imprest_attention/data/entities/attention_item.dart';
import 'package:imprest_cash/features/imprest_attention/domain/usecases/imprest_attention_usecases.dart';
import 'package:injectable/injectable.dart';

part 'imprest_attention_state.dart';

/// "Needs your attention" panel on the home screen (in-app alerts, D21/D22).
@injectable
class ImprestAttentionCubit extends Cubit<ImprestAttentionState> {
  ImprestAttentionCubit(this._usecases) : super(AttentionInitial());

  final ImprestAttentionUsecases _usecases;

  /// Loads the items. With [silent], items already on screen stay there
  /// while refreshing (no [AttentionLoading]), and a failed refresh keeps them.
  Future<void> load({bool silent = false}) async {
    final quiet = silent && state is AttentionLoaded;
    if (!quiet) emit(AttentionLoading());
    final result = await _usecases.items();
    if (isClosed) return;
    result.fold((f) {
      if (!quiet) emit(AttentionFailure(f));
    }, (items) => emit(AttentionLoaded(items)));
  }
}
