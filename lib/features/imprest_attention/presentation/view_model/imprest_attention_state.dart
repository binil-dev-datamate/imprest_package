part of 'imprest_attention_cubit.dart';

sealed class ImprestAttentionState {}

final class AttentionInitial extends ImprestAttentionState {}

class AttentionLoading extends ImprestAttentionState {}

class AttentionLoaded extends ImprestAttentionState {
  AttentionLoaded(this.items);
  final List<AttentionItem> items;
}

class AttentionFailure extends ImprestAttentionState {
  AttentionFailure(this.failure);
  final Failure failure;
}
