import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/imprest_idempotency.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/usecases/imprest_lookup_usecases.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_pool/domain/usecases/imprest_pool_usecases.dart';
import 'package:imprest_cash/features/imprest_recoup/data/entities/recoup_entities.dart';
import 'package:imprest_cash/features/imprest_recoup/data/model/api/recoup_requests.dart';
import 'package:imprest_cash/features/imprest_recoup/domain/usecases/imprest_recoup_usecases.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/features/imprest_request/domain/usecases/imprest_request_usecases.dart';
import 'package:injectable/injectable.dart';

part 'imprest_recoup_state.dart';

/// A closed request that cannot be refilled yet, with the reason.
class BlockedRequest {
  const BlockedRequest(this.request, this.reason);
  final RequestDetail request;
  final String reason;
}

/// Refills (IMP-10/11): list, new refill from signed invoices, detail, cancel.
@injectable
class ImprestRecoupCubit extends Cubit<ImprestRecoupState> {
  ImprestRecoupCubit(this._usecases, this._poolUsecases, this._requestUsecases, this._lookups) : super(RecoupInitial());

  final ImprestRecoupUsecases _usecases;
  final ImprestPoolUsecases _poolUsecases;
  final ImprestRequestUsecases _requestUsecases;
  final ImprestLookupUsecases _lookups;
  final ImprestIdempotency _idempotency = ImprestIdempotency();

  PoolDetail? _pool;
  PoolDetail? get pool => _pool;
  List<Recoup> _recoups = const [];
  List<Recoup> get recoups => _recoups;
  Recoup? _detail;
  Recoup? get detail => _detail;

  List<RequestDetail> _eligible = const [];
  List<RequestDetail> get eligible => _eligible;
  List<BlockedRequest> _blocked = const [];
  List<BlockedRequest> get blocked => _blocked;
  List<LookupItem> _books = const [];
  List<LookupItem> get books => _books;
  List<LookupItem> _instruments = const [];
  List<LookupItem> get instruments => _instruments;

  /// Verified bills on a signed request = cash taken - cash returned - dues.
  static double invoiceTotal(RequestDetail r) => r.amount - r.cashReturned - r.pendingDues;

  /// Latest issue date of the requests a refill would include.
  DateTime? get earliestRefillDate => _eligible
      .map((r) => r.issuedDate)
      .whereType<DateTime>()
      .fold<DateTime?>(null, (latest, d) => latest == null || d.isAfter(latest) ? d : latest);

  /// Refills can only be cancelled on an Active pool (409 POOL_NOT_ACTIVE).
  /// Unknown pool (no pool-read permission) leaves the check to the server.
  bool get canCancel =>
      ImprestPermissionManager.canCancelRecoup && (_pool == null || _pool!.status == PoolStatus.active);

  double get eligibleTotal => _eligible.fold(0, (s, r) => s + invoiceTotal(r));

  Future<bool> _ensurePool() async {
    if (_pool != null) return true;
    final result = await _poolUsecases.getCurrentPool();
    return result.fold((f) {
      emit(RecoupLoadFailure(f));
      return false;
    }, (p) {
      _pool = p;
      return true;
    });
  }

  Future<void> loadList() async {
    emit(RecoupLoading());
    if (!await _ensurePool()) return;
    final result = await _usecases.list(_pool!.id);
    result.fold((f) => emit(RecoupLoadFailure(f)), (list) {
      _recoups = list;
      emit(RecoupListLoaded(list));
    });
  }

  Future<void> loadNewForm() async {
    emit(RecoupLoading());
    _pool = null;
    if (!await _ensurePool()) return;
    final results = await Future.wait([
      _requestUsecases.byStatus(RequestStatus.signed),
      _requestUsecases.byStatus(RequestStatus.closed),
      _lookups.fetch(LookupKind.books),
      _lookups.fetch(LookupKind.instruments),
    ]);
    final failure = results.map((r) => r.fold((f) => f, (_) => null)).whereType<Failure>().firstOrNull;
    if (failure != null) {
      emit(RecoupLoadFailure(failure));
      return;
    }
    T value<T>(Either<Failure, dynamic> e) => e.getOrElse(() => throw StateError('checked')) as T;
    _eligible = value<List<RequestDetail>>(results[0]).where((r) => r.poolId == _pool!.id).toList();
    _blocked = [
      for (final r in value<List<RequestDetail>>(results[1]).where((r) => r.poolId == _pool!.id))
        BlockedRequest(r, r.hasDues ? 'Dues of ${r.pendingDues.toStringAsFixed(2)} not settled' : 'Covering note not signed'),
    ];
    _books = value<List<LookupItem>>(results[2]);
    _instruments = value<List<LookupItem>>(results[3]);
    emit(RecoupFormReady());
  }

  BookType bookTypeOf(int? bookId) {
    final id = bookId ?? _pool?.refillBookId;
    final book = _books.where((b) => b.id == id).firstOrNull;
    return book?.bookType ?? _pool?.refillBookType ?? BookType.unknown;
  }

  Future<void> create(CreateRecoupReq req) async {
    final pool = _pool;
    if (pool == null) return;
    await _act(RecoupAction.create, 'create-${pool.id}',
        (key) => _usecases.create(pool.id, req, bookTypeOf(req.bookId), _eligible.length, key, earliestDate: earliestRefillDate),
        (r) => 'Refill ${r.number} posted (${r.accountingVoucherNumber ?? ''}).');
  }

  Future<void> loadDetail(int id) async {
    emit(RecoupLoading());
    if (_pool == null && ImprestPermissionManager.canReadPool) {
      (await _poolUsecases.getCurrentPool()).fold((_) {}, (p) => _pool = p);
    }
    final result = await _usecases.get(id);
    result.fold((f) => emit(RecoupLoadFailure(f)), (r) {
      _detail = r;
      emit(RecoupDetailLoaded(r));
    });
  }

  Future<void> cancel(String reason) async {
    final r = _detail;
    if (r == null) return;
    await _act(RecoupAction.cancel, 'cancel-${r.id}', (key) => _usecases.cancel(r.id, reason, key), (x) {
      _detail = x;
      return 'Refill ${x.number} cancelled. Its invoices are ready to refill again.';
    });
    if (_detail != null) emit(RecoupDetailLoaded(_detail!));
  }

  Future<void> _act(RecoupAction action, String op, Future<Either<Failure, Recoup>> Function(String key) call,
      String Function(Recoup r) message) async {
    if (state is RecoupActionInProgress) return;
    emit(RecoupActionInProgress(action));
    final result = await call(_idempotency.keyFor(op));
    result.fold((f) {
      if (f.serverAnswered) _idempotency.clear(op);
      emit(RecoupActionFailure(action, f));
      if (action == RecoupAction.create) emit(RecoupFormReady());
    }, (r) {
      _idempotency.clear(op);
      emit(RecoupActionSuccess(action, message(r), r));
    });
  }
}
