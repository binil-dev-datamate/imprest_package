import 'dart:math' as math;

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/imprest_idempotency.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/usecases/imprest_lookup_usecases.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/features/imprest_request/data/model/api/request_requests.dart';
import 'package:imprest_cash/features/imprest_request/data/model/request_list_mode.dart';
import 'package:imprest_cash/features/imprest_request/domain/usecases/imprest_request_usecases.dart';
import 'package:injectable/injectable.dart';

part 'imprest_request_state.dart';

/// Cash requests: new request, lists and approval queues, and the request
/// detail actions (cancel, issue, receipt, closure, dues, covering note).
@injectable
class ImprestRequestCubit extends Cubit<ImprestRequestState> {
  ImprestRequestCubit(this._usecases, this._lookups) : super(RequestInitial());

  final ImprestRequestUsecases _usecases;
  final ImprestLookupUsecases _lookups;
  final ImprestIdempotency _idempotency = ImprestIdempotency();

  // New request form.
  List<LookupItem> _departments = const [];
  List<LookupItem> get departments => _departments;

  // Lists.
  RequestListMode _mode = RequestListMode.mine;
  RequestListMode get mode => _mode;
  List<RequestDetail> _items = const [];
  RequestStatus? _status;
  RequestStatus? get statusFilter => _status;
  String _search = '';
  int _page = 1;
  int _pageSize = 20;

  // Detail.
  RequestDetail? _detail;
  RequestDetail? get detail => _detail;

  Future<void> loadNewForm() async {
    emit(RequestLookupsLoading());
    final result = await _lookups.fetch(LookupKind.costCentres);
    result.fold((f) => emit(RequestLookupsFailure(f)), (items) {
      _departments = items;
      emit(RequestLookupsLoaded());
    });
  }

  Future<void> create(CreateRequestReq req) =>
      _act(RequestAction.create, (key) => _usecases.create(req, key), (r) => 'Request ${r.number} sent. Collect the cash from the custodian.');

  Future<void> loadList(RequestListMode mode, {RequestStatus? status}) async {
    _mode = mode;
    _status = mode.isQueue ? null : status;
    _page = 1;
    emit(RequestListLoading());
    final result = await _usecases.list(mode, status: _status);
    result.fold((f) => emit(RequestListFailure(f)), (items) {
      _items = items;
      _emitList();
    });
  }

  void search(String text) {
    _search = text.trim().toLowerCase();
    _page = 1;
    _emitList();
  }

  void setPage(int page) {
    _page = page;
    _emitList();
  }

  void setPageSize(int size) {
    _pageSize = size;
    _page = 1;
    _emitList();
  }

  void _emitList() {
    final filtered = _search.isEmpty
        ? _items
        : _items
            .where((r) => '${r.number} ${r.requesterName} ${r.purpose} ${r.departmentName}'.toLowerCase().contains(_search))
            .toList();
    final totalPages = math.max(1, (filtered.length / _pageSize).ceil());
    _page = _page.clamp(1, totalPages);
    final pageItems = filtered.skip((_page - 1) * _pageSize).take(_pageSize).toList();
    emit(RequestListLoaded(
      items: pageItems,
      totalItems: filtered.length,
      page: _page,
      totalPages: totalPages,
      pageSize: _pageSize,
      total: filtered.fold<double>(0, (s, r) => s + r.amount),
    ));
  }

  Future<void> loadDetail(int id) async {
    emit(RequestDetailLoading());
    final result = await _usecases.get(id);
    result.fold((f) => emit(RequestDetailFailure(f)), (r) {
      _detail = r;
      emit(RequestDetailLoaded(r));
    });
  }

  Future<void> cancel(String? reason) =>
      _detailAct(RequestAction.cancel, (r, key) => _usecases.cancel(r.id, reason, key), (r) => 'Request ${r.number} cancelled.');

  Future<void> issue(String? remarks) => _detailAct(RequestAction.issue, (r, key) => _usecases.issue(r.id, remarks, key),
      (r) => 'Cash issued on ${r.voucherNumber}. Get the voucher signed by ${r.requesterName}.');

  Future<void> recordReceipt(String? remarks) => _detailAct(
      RequestAction.receipt, (r, key) => _usecases.recordReceipt(r.id, remarks, key), (r) => 'Signed voucher recorded.');

  Future<void> closeRequest(double verifiedBills, double? cashReturned, String? remarks) => _detailAct(
        RequestAction.close,
        (r, key) => _usecases.close(r, verifiedBills, cashReturned, remarks, key),
        (r) => r.hasDues ? 'Request closed. ${r.pendingDues.toStringAsFixed(2)} is still due.' : 'Request closed (${r.closureNumber}).',
      );

  Future<void> settleDues(double? amount, String? remarks) => _detailAct(
        RequestAction.settleDues,
        (r, key) => _usecases.settleDues(r, amount, remarks, key),
        (r) => r.hasDues ? 'Payment recorded. ${r.pendingDues.toStringAsFixed(2)} is still due.' : 'Dues fully settled.',
      );

  Future<void> signCoveringNote(String? remarks) => _detailAct(
      RequestAction.coveringNote, (r, key) => _usecases.signCoveringNote(r.id, remarks, key), (r) => 'Covering note signed. Ready to refill.');

  Future<void> _detailAct(RequestAction action, Future<Either<Failure, RequestDetail>> Function(RequestDetail r, String key) call,
      String Function(RequestDetail r) message) async {
    final current = _detail;
    if (current == null) return;
    await _act(action, (key) => call(current, key), message);
  }

  Future<void> _act(RequestAction action, Future<Either<Failure, RequestDetail>> Function(String key) call,
      String Function(RequestDetail r) message) async {
    if (state is RequestActionInProgress) return;
    emit(RequestActionInProgress(action));
    final op = '${action.name}-${_detail?.id ?? 0}';
    final result = await call(_idempotency.keyFor(op));
    result.fold((f) {
      if (f.serverAnswered) _idempotency.clear(op);
      emit(RequestActionFailure(action, f));
      if (_detail != null && action != RequestAction.create) emit(RequestDetailLoaded(_detail!));
    }, (r) {
      _idempotency.clear(op);
      if (action != RequestAction.create) _detail = r;
      emit(RequestActionSuccess(action, message(r), r));
      if (action != RequestAction.create) emit(RequestDetailLoaded(r));
    });
  }
}
