part of 'imprest_policy_cubit.dart';

sealed class ImprestPolicyState {}

final class PolicyInitial extends ImprestPolicyState {}

abstract class PolicyLoadStates extends ImprestPolicyState {}

class PolicyLoading extends PolicyLoadStates {}

class PolicyLoaded extends PolicyLoadStates {
  PolicyLoaded(this.policy);
  final PoolPolicy policy;
}

class PolicyLoadFailure extends PolicyLoadStates {
  PolicyLoadFailure(this.failure);
  final Failure failure;
}

abstract class PolicySaveStates extends ImprestPolicyState {}

class PolicySaving extends PolicySaveStates {}

class PolicySaveSuccess extends PolicySaveStates {
  PolicySaveSuccess(this.message);
  final String message;
}

class PolicySaveFailure extends PolicySaveStates {
  PolicySaveFailure(this.failure);
  final Failure failure;
}
