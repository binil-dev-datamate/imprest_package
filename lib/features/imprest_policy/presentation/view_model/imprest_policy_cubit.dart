import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/core/network/imprest_idempotency.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/usecases/imprest_lookup_usecases.dart';
import 'package:imprest_cash/features/imprest_policy/data/entities/policy_entities.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/api/policy_requests.dart';
import 'package:imprest_cash/features/imprest_policy/domain/usecases/imprest_policy_usecases.dart';
import 'package:imprest_cash/features/imprest_pool/domain/usecases/imprest_pool_usecases.dart';
import 'package:injectable/injectable.dart';

part 'imprest_policy_state.dart';

/// Spending policy (IMP-03): per-expense limit, default person limit, alert
/// thresholds and per-person overrides.
@injectable
class ImprestPolicyCubit extends Cubit<ImprestPolicyState> {
  ImprestPolicyCubit(this._usecases, this._poolUsecases, this._lookups) : super(PolicyInitial());

  final ImprestPolicyUsecases _usecases;
  final ImprestPoolUsecases _poolUsecases;
  final ImprestLookupUsecases _lookups;
  final ImprestIdempotency _idempotency = ImprestIdempotency();

  PoolPolicy? _policy;
  PoolPolicy? get policy => _policy;

  List<LookupItem> _users = const [];

  /// Policy and person limits cannot change on a Closed pool (409 POOL_NOT_ACTIVE).
  bool _poolActive = true;
  bool get canEdit => _poolActive && ImprestPermissionManager.canUpdatePolicy;
  List<LookupItem> get users => _users;

  Future<void> load() async {
    emit(PolicyLoading());
    final pool = await _poolUsecases.getCurrentPool();
    final poolId = pool.fold((f) => null, (p) => p.id);
    _poolActive = pool.fold((_) => false, (p) => p.status != PoolStatus.closed);
    if (poolId == null) {
      emit(PolicyLoadFailure(pool.fold((f) => f, (_) => throw StateError('unreachable'))));
      return;
    }
    final results = await Future.wait([_usecases.getPolicy(poolId), _lookups.fetch(LookupKind.users)]);
    final policy = results[0] as Either<Failure, PoolPolicy>;
    final users = results[1] as Either<Failure, List<LookupItem>>;
    users.fold((_) {}, (u) => _users = u);
    policy.fold((f) => emit(PolicyLoadFailure(f)), (p) {
      _policy = p;
      emit(PolicyLoaded(p));
    });
  }

  Future<void> save(UpdatePolicyReq req) =>
      _write('policy', (key) => _usecases.updatePolicy(_policy!.poolId, req, key), (PoolPolicy p) {
        _policy = p;
        return 'Spending policy saved.';
      });

  Future<void> setPersonLimit(int userId, double? amount) =>
      _write('limit-$userId', (key) => _usecases.setPersonLimit(_policy!.poolId, userId, amount, key), (PersonLimit l) {
        final others = _policy!.personLimits.where((x) => x.userId != l.userId);
        _policy = _copyWithLimits([...others, l]);
        return 'Limit for ${l.userName} set.';
      });

  Future<void> removePersonLimit(PersonLimit limit) =>
      _write('remove-${limit.userId}', (_) => _usecases.removePersonLimit(_policy!.poolId, limit.userId), (void _) {
        _policy = _copyWithLimits(_policy!.personLimits.where((x) => x.userId != limit.userId).toList());
        return '${limit.userName} is back on the default limit.';
      });

  PoolPolicy _copyWithLimits(List<PersonLimit> limits) {
    final p = _policy!;
    return PoolPolicy(
      poolId: p.poolId,
      currencyCode: p.currencyCode,
      decimalPrecision: p.decimalPrecision,
      perExpenseLimit: p.perExpenseLimit,
      defaultPersonLimit: p.defaultPersonLimit,
      lowBalanceAlertPercent: p.lowBalanceAlertPercent,
      settlementDueDays: p.settlementDueDays,
      requireFullCycleClosure: p.requireFullCycleClosure,
      updatedBy: p.updatedBy,
      updatedAt: p.updatedAt,
      personLimits: limits,
    );
  }

  Future<void> _write<T>(String op, Future<Either<Failure, T>> Function(String key) call, String Function(T value) onSuccess) async {
    if (_policy == null || state is PolicySaving) return;
    emit(PolicySaving());
    final result = await call(_idempotency.keyFor(op));
    result.fold((f) {
      if (f.serverAnswered) _idempotency.clear(op);
      emit(PolicySaveFailure(f));
    }, (value) {
      _idempotency.clear(op);
      emit(PolicySaveSuccess(onSuccess(value)));
    });
    emit(PolicyLoaded(_policy!));
  }
}
