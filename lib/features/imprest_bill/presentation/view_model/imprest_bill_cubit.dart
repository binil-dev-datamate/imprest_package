import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/imprest_idempotency.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/features/imprest_bill/data/entities/bill_entities.dart';
import 'package:imprest_cash/features/imprest_bill/data/model/api/bill_requests.dart';
import 'package:imprest_cash/features/imprest_bill/data/model/bill_form.dart';
import 'package:imprest_cash/features/imprest_bill/domain/usecases/imprest_bill_usecases.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/usecases/imprest_lookup_usecases.dart';
import 'package:imprest_cash/features/imprest_pool/domain/usecases/imprest_pool_usecases.dart';
import 'package:injectable/injectable.dart';

part 'imprest_bill_state.dart';

/// Bills on a request (IMP-06/07): list, add, edit, delete and verify.
@injectable
class ImprestBillCubit extends Cubit<ImprestBillState> {
  ImprestBillCubit(this._usecases, this._poolUsecases, this._lookups) : super(BillInitial());

  final ImprestBillUsecases _usecases;
  final ImprestPoolUsecases _poolUsecases;
  final ImprestLookupUsecases _lookups;
  final ImprestIdempotency _idempotency = ImprestIdempotency();

  List<Bill> _bills = const [];
  List<Bill> get bills => _bills;

  /// Accepted bills total, used for closure.
  double get acceptedTotal => _bills.where((b) => b.status == BillStatus.accepted).fold(0, (s, b) => s + b.total);

  /// Expense accounts a checker may choose (the pool's allowed accounts).
  List<LookupItem> _accounts = const [];
  List<LookupItem> get accounts => _accounts;

  Future<void> loadBills(int requestId) async {
    emit(BillListLoading());
    final result = await _usecases.list(requestId);
    result.fold((f) => emit(BillListFailure(f)), (bills) {
      _bills = bills;
      emit(BillListLoaded(bills));
    });
  }

  /// Loads the pool's allowed expense accounts; falls back to the active
  /// expense account lookup when the user cannot read the pool.
  Future<void> loadAccounts() async {
    if (_accounts.isNotEmpty) return;
    if (ImprestPermissionManager.canReadPool) {
      final pool = await _poolUsecases.getCurrentPool();
      final fromPool = pool.fold((_) => null, (p) => [
            for (final a in p.allowedAccounts.where((a) => a.isActive)) LookupItem(id: a.expenseAccountId, name: a.accountName, code: a.accountCode)
          ]);
      if (fromPool != null) {
        _accounts = fromPool;
        return;
      }
    }
    final lookup = await _lookups.fetch(LookupKind.expenseAccounts);
    lookup.fold((f) => emit(BillActionFailure(BillAction.verify, f)), (items) => _accounts = items.where((a) => a.isActive).toList());
  }

  Future<void> save({required int requestId, required BillForm form, Bill? existing, DateTime? issuedDate}) =>
      _act(BillAction.save, 'save-${existing?.id ?? requestId}', (key) async {
        final result = await _usecases.save(requestId: requestId, existing: existing, req: form.toRequest(), issuedDate: issuedDate, key: key);
        return result.map((b) => '${existing == null ? 'Bill added' : 'Bill updated'} (${b.billNumber}); waiting for checking.');
      });

  Future<void> delete(Bill bill) => _act(BillAction.delete, 'delete-${bill.id}', (_) async {
        final result = await _usecases.delete(bill.id);
        return result.map((_) {
          _bills = _bills.where((b) => b.id != bill.id).toList();
          return 'Bill ${bill.billNumber} deleted.';
        });
      });

  Future<void> accept(Bill bill, {int? defaultAccountId, Map<int, int> lineAccounts = const {}}) =>
      _verify(bill, VerifyBillReq.accept(defaultExpenseAccountId: defaultAccountId, lineAccounts: lineAccounts), 'accepted');

  Future<void> returnBill(Bill bill, String reason) => _verify(bill, VerifyBillReq.returnBill(reason), 'returned');

  Future<void> _verify(Bill bill, VerifyBillReq req, String word) =>
      _act(BillAction.verify, 'verify-${bill.id}', (key) async {
        final result = await _usecases.verify(bill, req, _accounts.map((a) => a.id).toSet(), key);
        return result.map((b) {
          _bills = [for (final x in _bills) x.id == b.id ? b : x];
          return 'Bill ${b.billNumber} $word.';
        });
      });

  Future<void> _act(BillAction action, String op, Future<Either<Failure, String>> Function(String key) call) async {
    if (state is BillActionInProgress) return;
    emit(BillActionInProgress(action));
    final result = await call(_idempotency.keyFor(op));
    result.fold((f) {
      if (f.serverAnswered) _idempotency.clear(op);
      emit(BillActionFailure(action, f));
    }, (message) {
      _idempotency.clear(op);
      emit(BillActionSuccess(action, message));
    });
    emit(BillListLoaded(_bills));
  }
}
