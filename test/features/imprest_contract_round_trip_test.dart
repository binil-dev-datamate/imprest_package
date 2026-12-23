import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imprest_cash/core/config/imprest_data_mode.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_bill/domain/usecases/imprest_bill_usecases.dart';
import 'package:imprest_cash/features/imprest_policy/domain/usecases/imprest_policy_usecases.dart';
import 'package:imprest_cash/features/imprest_pool/domain/usecases/imprest_pool_usecases.dart';
import 'package:imprest_cash/features/imprest_recoup/domain/usecases/imprest_recoup_usecases.dart';
import 'package:imprest_cash/features/imprest_report/data/model/api/audit_query.dart';
import 'package:imprest_cash/features/imprest_report/domain/usecases/imprest_report_usecases.dart';
import 'package:imprest_cash/features/imprest_request/data/model/request_list_mode.dart';
import 'package:imprest_cash/features/imprest_request/domain/usecases/imprest_request_usecases.dart';
import 'package:imprest_cash/mock/mock_imprest_server.dart';
import 'package:imprest_cash/mock/mock_personas.dart';
import 'package:imprest_cash/mock/mock_session.dart';
import 'package:imprest_cash/session/host_session.dart';

/// Parses every main response through the real repositories and DTOs, with
/// the mock server answering in the contract's shape. A status the DTOs do
/// not know would show up here as `unknown`.
void main() {
  late int poolId;

  setUpAll(() async {
    imprestUseMockApi = true;
    await getIt.reset();
    MockImprestServer.reset();
    MockControl.persona.value = MockPersonas.financeManager;
    MockControl.scenario.value = MockScenario.normal;
    await configureDependencies(GlobalKey<NavigatorState>());
    applyMockSession(getIt<HostSessionStore>());
    final pool = (await getIt<ImprestPoolUsecases>().getCurrentPool()).getOrElse(() => throw 'no pool');
    poolId = pool.id;
  });

  test('pool, balance and changes', () async {
    final pool = (await getIt<ImprestPoolUsecases>().getCurrentPool()).getOrElse(() => throw 'pool');
    expect(pool.status, isNot(PoolStatus.unknown));
    final b = pool.balance;
    expect(b.cashInBox + b.cashWithPeople + b.pendingDues + b.billsNotYetRefilled, closeTo(b.fixedAmount, 0.005));
    final changes = (await getIt<ImprestPoolUsecases>().getChanges(poolId)).getOrElse(() => throw 'changes');
    expect(changes.map((c) => c.status), containsAll([PoolChangeStatus.values.firstWhere((s) => s.wire == 'Approved'), PoolChangeStatus.values.firstWhere((s) => s.wire == 'Pending')]));
  });

  test('requests and their bills', () async {
    final requests = (await getIt<ImprestRequestUsecases>().list(RequestListMode.all)).getOrElse(() => throw 'requests');
    expect(requests, isNotEmpty);
    expect(requests.where((r) => r.status == RequestStatus.unknown), isEmpty);
    final issued = requests.firstWhere((r) => r.status.wire == 'Issued');
    final bills = (await getIt<ImprestBillUsecases>().list(issued.id)).getOrElse(() => throw 'bills');
    for (final bill in bills) {
      expect(bill.status, isNot(BillStatus.unknown));
      expect(bill.total, closeTo(bill.lines.fold<double>(0, (s, l) => s + l.amount), 0.005));
    }
  });

  test('policy, refills and reports', () async {
    final pool = (await getIt<ImprestPoolUsecases>().getCurrentPool()).getOrElse(() => throw 'pool');
    final policy = (await getIt<ImprestPolicyUsecases>().getPolicy(poolId)).getOrElse(() => throw 'policy');
    expect(policy.perExpenseLimit, greaterThan(0));
    final recoups = (await getIt<ImprestRecoupUsecases>().list(poolId)).getOrElse(() => throw 'recoups');
    expect(recoups.where((r) => r.status == RecoupStatus.unknown), isEmpty);
    final reports = getIt<ImprestReportUsecases>();
    final statement = (await reports.statement(poolId, null, null)).getOrElse(() => throw 'statement');
    expect(statement.invariantBalanced, isTrue);
    expect(statement.closingCashInBox, closeTo(statement.currentCashInBox, 0.005));
    final register = (await reports.register(poolId)).getOrElse(() => throw 'register');
    expect(register.rows, isNotEmpty);
    final controls = (await reports.controls(pool)).getOrElse(() => throw 'controls');
    expect(controls.map((c) => c.code), containsAll(['INVARIANT', 'GL_MATCH', 'OVERDUE']));
    final audit = (await reports.audit(poolId, const AuditQuery())).getOrElse(() => throw 'audit');
    expect(audit.items, isNotEmpty);
  });
}
