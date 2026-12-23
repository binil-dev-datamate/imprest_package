part of 'imprest_request_cubit.dart';

sealed class ImprestRequestState {}

final class RequestInitial extends ImprestRequestState {}

// New request lookups.
abstract class RequestLookupStates extends ImprestRequestState {}

class RequestLookupsLoading extends RequestLookupStates {}

class RequestLookupsLoaded extends RequestLookupStates {}

class RequestLookupsFailure extends RequestLookupStates {
  RequestLookupsFailure(this.failure);
  final Failure failure;
}

// Lists and queues.
abstract class RequestListStates extends ImprestRequestState {}

class RequestListLoading extends RequestListStates {}

class RequestListLoaded extends RequestListStates {
  RequestListLoaded({
    required this.items,
    required this.totalItems,
    required this.page,
    required this.totalPages,
    required this.pageSize,
    required this.total,
  });

  final List<RequestDetail> items;
  final int totalItems;
  final int page;
  final int totalPages;
  final int pageSize;

  /// Sum of requested amounts across all filtered rows.
  final double total;
}

class RequestListFailure extends RequestListStates {
  RequestListFailure(this.failure);
  final Failure failure;
}

// Detail.
abstract class RequestDetailStates extends ImprestRequestState {}

class RequestDetailLoading extends RequestDetailStates {}

class RequestDetailLoaded extends RequestDetailStates {
  RequestDetailLoaded(this.request);
  final RequestDetail request;
}

class RequestDetailFailure extends RequestDetailStates {
  RequestDetailFailure(this.failure);
  final Failure failure;
}

// Writes.
enum RequestAction { create, cancel, issue, receipt, close, settleDues, coveringNote }

abstract class RequestActionStates extends ImprestRequestState {
  RequestActionStates(this.action);
  final RequestAction action;
}

class RequestActionInProgress extends RequestActionStates {
  RequestActionInProgress(super.action);
}

class RequestActionSuccess extends RequestActionStates {
  RequestActionSuccess(super.action, this.message, this.request);
  final String message;
  final RequestDetail request;
}

class RequestActionFailure extends RequestActionStates {
  RequestActionFailure(super.action, this.failure);
  final Failure failure;
}
