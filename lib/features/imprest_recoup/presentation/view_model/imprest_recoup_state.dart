part of 'imprest_recoup_cubit.dart';

sealed class ImprestRecoupState {}

final class RecoupInitial extends ImprestRecoupState {}

abstract class RecoupLoadStates extends ImprestRecoupState {}

class RecoupLoading extends RecoupLoadStates {}

class RecoupListLoaded extends RecoupLoadStates {
  RecoupListLoaded(this.recoups);
  final List<Recoup> recoups;
}

class RecoupFormReady extends RecoupLoadStates {}

class RecoupDetailLoaded extends RecoupLoadStates {
  RecoupDetailLoaded(this.recoup);
  final Recoup recoup;
}

class RecoupLoadFailure extends RecoupLoadStates {
  RecoupLoadFailure(this.failure);
  final Failure failure;
}

enum RecoupAction { create, cancel }

abstract class RecoupActionStates extends ImprestRecoupState {
  RecoupActionStates(this.action);
  final RecoupAction action;
}

class RecoupActionInProgress extends RecoupActionStates {
  RecoupActionInProgress(super.action);
}

class RecoupActionSuccess extends RecoupActionStates {
  RecoupActionSuccess(super.action, this.message, this.recoup);
  final String message;
  final Recoup recoup;
}

class RecoupActionFailure extends RecoupActionStates {
  RecoupActionFailure(super.action, this.failure);
  final Failure failure;
}
