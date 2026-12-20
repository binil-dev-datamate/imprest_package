part of 'imprest_pool_cubit.dart';

sealed class ImprestPoolState {}

final class PoolInitial extends ImprestPoolState {}

// Load the current pool.
abstract class PoolLoadStates extends ImprestPoolState {}

class PoolLoading extends PoolLoadStates {}

class PoolLoaded extends PoolLoadStates {
  PoolLoaded(this.pool);
  final PoolDetail pool;
}

/// The branch has no pool yet (`NO_ACTIVE_POOL`).
class PoolNotSetUp extends PoolLoadStates {
  PoolNotSetUp(this.message);
  final String message;
}

class PoolLoadFailure extends PoolLoadStates {
  PoolLoadFailure(this.failure);
  final Failure failure;
}

// Lookups for forms.
abstract class PoolLookupStates extends ImprestPoolState {}

class PoolLookupsLoading extends PoolLookupStates {}

class PoolLookupsLoaded extends PoolLookupStates {}

class PoolLookupsFailure extends PoolLookupStates {
  PoolLookupsFailure(this.failure);
  final Failure failure;
}

// Pool changes list.
abstract class PoolChangesStates extends ImprestPoolState {}

class PoolChangesLoading extends PoolChangesStates {}

class PoolChangesLoaded extends PoolChangesStates {
  PoolChangesLoaded(this.changes);
  final List<PoolChange> changes;
}

class PoolChangesFailure extends PoolChangesStates {
  PoolChangesFailure(this.failure);
  final Failure failure;
}

// Writes.
enum PoolAction { create, fund, sign, requestChange, decideChange }

abstract class PoolActionStates extends ImprestPoolState {
  PoolActionStates(this.action);
  final PoolAction action;
}

class PoolActionInProgress extends PoolActionStates {
  PoolActionInProgress(super.action);
}

class PoolActionSuccess extends PoolActionStates {
  PoolActionSuccess(super.action, this.message);
  final String message;
}

class PoolActionFailure extends PoolActionStates {
  PoolActionFailure(super.action, this.failure);
  final Failure failure;
}
