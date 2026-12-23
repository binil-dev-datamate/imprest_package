import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/imprest_idempotency.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/usecases/imprest_lookup_usecases.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_pool/data/model/api/pool_requests.dart';
import 'package:imprest_cash/features/imprest_pool/domain/usecases/imprest_pool_usecases.dart';
import 'package:injectable/injectable.dart';

part 'imprest_pool_state.dart';

/// Pool overview, setup, funding, custodian signature and pool changes.
@injectable
class ImprestPoolCubit extends Cubit<ImprestPoolState> {
  ImprestPoolCubit(this._usecases, this._lookups) : super(PoolInitial());

  final ImprestPoolUsecases _usecases;
  final ImprestLookupUsecases _lookups;
  final ImprestIdempotency _idempotency = ImprestIdempotency();

  PoolDetail? _pool;
  PoolDetail? get pool => _pool;

  List<PoolChange> _changes = const [];
  List<PoolChange> get changes => _changes;

  LookupSet _lookupSet = const {};
  List<LookupItem> lookup(LookupKind kind) => _lookupSet[kind] ?? const [];

  /// Loads the branch's current pool. With [silent], a pool already on
  /// screen stays there while refreshing (no [PoolLoading]), and a failed
  /// refresh keeps it instead of showing the error.
  Future<void> loadPool({bool silent = false}) async {
    final quiet = silent && (state is PoolLoaded || state is PoolNotSetUp);
    if (!quiet) emit(PoolLoading());
    final result = await _usecases.getCurrentPool();
    if (isClosed) return;
    result.fold(
      (failure) {
        if (failure.code == noActivePoolCode) {
          emit(PoolNotSetUp(failure.message));
        } else if (!quiet) {
          emit(PoolLoadFailure(failure));
        }
      },
      (pool) {
        _pool = pool;
        emit(PoolLoaded(pool));
      },
    );
  }

  Future<void> loadPoolAndChanges() async {
    await loadPool();
    if (_pool != null) await loadChanges();
  }

  /// Lists for the setup form and the bank instrument fields.
  Future<void> loadLookups(List<LookupKind> kinds) async {
    emit(PoolLookupsLoading());
    final result = await _lookups.fetchAll(kinds);
    result.fold((f) => emit(PoolLookupsFailure(f)), (set) {
      _lookupSet = {..._lookupSet, ...set};
      emit(PoolLookupsLoaded());
    });
  }

  Future<void> createPool(CreatePoolReq req) => _run(PoolAction.create, (key) => _usecases.createPool(req, key),
      onSuccess: (PoolDetail p) {
    _pool = p;
    return 'Pool ${p.name} created. Fund it next.';
  });

  Future<void> fundPool(FundPoolReq req) => _withPool((pool) => _run(PoolAction.fund, (key) => _usecases.fundPool(pool, req, key),
          onSuccess: (PoolDetail p) {
        _pool = p;
        return 'Pool funded (${p.fundingVoucherNumber}). The custodian must now sign for the cash.';
      }));

  Future<void> signFunding(String? remarks) =>
      _withPool((pool) => _run(PoolAction.sign, (key) => _usecases.signFunding(pool.id, remarks, key), onSuccess: (PoolDetail p) {
            _pool = p;
            return 'Signed. The pool is now active.';
          }));

  Future<void> loadChanges() => _withPool((pool) async {
        emit(PoolChangesLoading());
        final result = await _usecases.getChanges(pool.id);
        result.fold((f) => emit(PoolChangesFailure(f)), (list) {
          _changes = list;
          emit(PoolChangesLoaded(list));
        });
      });

  Future<void> requestChange(PoolChangeType type, double? newAmount, String reason) => _withPool((pool) => _run(
        PoolAction.requestChange,
        (key) => _usecases.createChange(pool, type, newAmount, reason, key),
        onSuccess: (PoolChange c) => '${c.changeType.label} request sent for approval.',
        reload: true,
      ));

  Future<void> approveChange(PoolChange change, DateTime? effectiveDate, InstrumentInput instrument) => _withPool((pool) => _run(
        PoolAction.decideChange,
        (key) => _usecases.approveChange(pool, change, effectiveDate, instrument, key),
        onSuccess: (PoolChange c) => 'Change approved (${c.voucherNumber ?? ''}).',
        reload: true,
      ));

  Future<void> rejectChange(PoolChange change, String reason) => _withPool((pool) => _run(
        PoolAction.decideChange,
        (key) => _usecases.rejectChange(pool.id, change.id, reason, key),
        onSuccess: (PoolChange c) => 'Change rejected.',
        reload: true,
      ));

  Future<void> _withPool(Future<void> Function(PoolDetail pool) action) async {
    final pool = _pool;
    if (pool == null) return;
    await action(pool);
  }

  Future<void> _run<T>(
    PoolAction action,
    Future<Either<Failure, T>> Function(String key) call, {
    required String Function(T value) onSuccess,
    bool reload = false,
  }) async {
    if (state is PoolActionInProgress) return;
    emit(PoolActionInProgress(action));
    final key = _idempotency.keyFor(action.name);
    final result = await call(key);
    result.fold(
      (f) {
        if (f.serverAnswered) _idempotency.clear(action.name);
        emit(PoolActionFailure(action, f));
      },
      (value) {
        _idempotency.clear(action.name);
        emit(PoolActionSuccess(action, onSuccess(value)));
      },
    );
    if (reload && result.isRight()) {
      await loadPool();
      await loadChanges();
    } else if (result.isRight() && _pool != null) {
      emit(PoolLoaded(_pool!));
    }
  }
}
