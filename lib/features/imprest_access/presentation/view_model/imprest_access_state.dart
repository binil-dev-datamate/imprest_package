part of 'imprest_access_cubit.dart';

sealed class ImprestAccessState {}

final class AccessInitial extends ImprestAccessState {}

class AccessLoading extends ImprestAccessState {}

class AccessReady extends ImprestAccessState {
  AccessReady(this.permissions);
  final Set<String> permissions;
}

class AccessFailure extends ImprestAccessState {
  AccessFailure(this.failure);
  final Failure failure;
}
