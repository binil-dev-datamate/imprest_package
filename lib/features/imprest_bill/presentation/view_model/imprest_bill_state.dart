part of 'imprest_bill_cubit.dart';

sealed class ImprestBillState {}

final class BillInitial extends ImprestBillState {}

abstract class BillListStates extends ImprestBillState {}

class BillListLoading extends BillListStates {}

class BillListLoaded extends BillListStates {
  BillListLoaded(this.bills);
  final List<Bill> bills;
}

class BillListFailure extends BillListStates {
  BillListFailure(this.failure);
  final Failure failure;
}

enum BillAction { save, delete, verify }

abstract class BillActionStates extends ImprestBillState {
  BillActionStates(this.action);
  final BillAction action;
}

class BillActionInProgress extends BillActionStates {
  BillActionInProgress(super.action);
}

class BillActionSuccess extends BillActionStates {
  BillActionSuccess(super.action, this.message);
  final String message;
}

class BillActionFailure extends BillActionStates {
  BillActionFailure(super.action, this.failure);
  final Failure failure;
}
