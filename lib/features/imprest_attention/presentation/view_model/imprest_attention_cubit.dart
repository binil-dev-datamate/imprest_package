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

  Future<void> load() async {
    emit(AttentionLoading());
    final result = await _usecases.items();
    result.fold((f) => emit(AttentionFailure(f)), (items) => emit(AttentionLoaded(items)));
  }
}
