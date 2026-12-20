import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imprest_cash/core/config/imprest_data_mode.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/errors/exceptions.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_headers_interceptor.dart';
import 'package:imprest_cash/features/imprest_attention/data/entities/attention_item.dart';
import 'package:imprest_cash/features/imprest_attention/domain/usecases/imprest_attention_usecases.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/api/policy_requests.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/validators/policy_validators.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_pool/domain/usecases/imprest_pool_usecases.dart';
import 'package:imprest_cash/features/imprest_recoup/data/model/api/recoup_requests.dart';
import 'package:imprest_cash/features/imprest_recoup/data/model/validators/recoup_validators.dart';
import 'package:imprest_cash/features/imprest_report/data/entities/report_entities.dart';
import 'package:imprest_cash/features/imprest_report/data/model/api/audit_query.dart';
import 'package:imprest_cash/features/imprest_report/domain/usecases/imprest_report_usecases.dart';
import 'package:imprest_cash/features/imprest_request/domain/repositories/imprest_request_repository.dart';
import 'package:imprest_cash/mock/mock_imprest_server.dart';
import 'package:imprest_cash/mock/mock_personas.dart';
import 'package:imprest_cash/mock/mock_session.dart';
import 'package:imprest_cash/session/host_session.dart';

/// Checks against `imprest_api_documentation.md` (the backend branch
/// feat/imprest-cash-addon): headers, new DTO shapes and new rules.
void main() {
  final throwsValidation = throwsA(isA<ValidationException>());

  group('session headers (doc 1.1)', () {
    test('sends the token as the access_token cookie and the branch header', () {
      final store = HostSessionStore()..apply(buildMockSession(MockPersonas.custodian, MockScenario.normal));
      final options = RequestOptions(path: '/api/v1/imprest/pools/current');
      ImprestHeadersInterceptor(store).onRequest(options, RequestInterceptorHandler());
      expect(options.headers['Cookie'], 'access_token=mock-token-42');
      expect(options.headers['X-Branch-Id'], '2');
      expect(options.headers.containsKey('Authorization'), isFalse);
    });

    test('a gateway 401 becomes a sign-in message', () {
      final failure = mapDioException(DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: RequestOptions(), statusCode: 401, data: {'message': 'TokenExpired'}),
      ));
      expect(failure.message, contains('sign in to Accounting again'));
    });
  });

  group('DTOs from the doc examples', () {
    test('AttentionSummaryDto with no pool', () {
      final s = AttentionSummary.fromJson({'poolId': null, 'totalAlerts': 0, 'items': <Object>[]});
      expect(s.poolId, isNull);
      expect(s.items, isEmpty);
    });

    test('AttentionItemDto', () {
      final i = AttentionItem.fromJson({
        'type': 'OverdueAdvances',
        'severity': 'Critical',
        'title': 'Overdue cash advances',
        'message': '1 issued advance(s) have exceeded the 7-day settlement window.',
        'count': 1,
        'amount': 2000.00,
        'relatedIds': [104],
      });
      expect(i.type, AttentionType.overdueAdvances);
      expect(i.level, AlertLevel.critical);
      expect(i.relatedIds, [104]);
    });

    test('PagedAuditLogDto and the change summary', () {
      final page = AuditPage.fromJson({
        'page': 1,
        'limit': 50,
        'totalCount': 24,
        'totalPages': 1,
        'items': [
          {
            'id': 901,
            'entityType': 'ImprestPoolChange',
            'entityId': '4',
            'action': 'Approved',
            'actorUserId': 7,
            'actorName': 'Finance Manager',
            'occurredAtUtc': '2026-12-10T04:15:00Z',
            'oldValues': {'fixedAmount': 20000.00, 'status': 'Pending'},
            'newValues': {'fixedAmount': 30000.00, 'status': 'Approved', 'voucherNumber': 'CHG-2026-0001'},
          },
        ],
      });
      final e = page.items.single;
      expect(AuditEntityType.labelOf(e.entityType), 'Pool change');
      expect(e.changes, contains('fixedAmount: 20000.0 -> 30000.0'));
      expect(e.changes, contains('voucherNumber: CHG-2026-0001'));
    });

    test('audit query uses limit and the doc filters', () {
      final q = AuditQuery(page: 2, limit: 100, entityType: AuditEntityType.bill, actorUserId: 0, from: DateTime(2026, 12, 1)).toQuery();
      expect(q, containsPair('limit', 100));
      expect(q, containsPair('entityType', 'ImprestBill'));
      expect(q, containsPair('actorUserId', 0));
      expect(q.containsKey('pageSize'), isFalse);
    });

    test('policy sends requireFullCycleClosure only when set', () {
      expect(const UpdatePolicyReq(perExpenseLimit: 1, defaultPersonLimit: 2).toJson().containsKey('requireFullCycleClosure'), isFalse);
      expect(const UpdatePolicyReq(perExpenseLimit: 1, defaultPersonLimit: 2, requireFullCycleClosure: true).toJson(),
          containsPair('requireFullCycleClosure', true));
    });
  });

  group('validators (doc 0.C)', () {
    test('low cash alert allows 1 to 100', () {
      PolicyValidators.update(const UpdatePolicyReq(perExpenseLimit: 1, defaultPersonLimit: 2, lowBalanceAlertPercent: 100));
      expect(() => PolicyValidators.update(const UpdatePolicyReq(perExpenseLimit: 1, defaultPersonLimit: 2, lowBalanceAlertPercent: 101)),
          throwsValidation);
    });

    test('emergency refill needs remarks; refill date not before the cash went out', () {
      expect(() => RecoupValidators.create(const CreateRecoupReq(type: 'Emergency'), bookType: BookType.cash, eligibleCount: 1),
          throwsValidation);
      RecoupValidators.create(const CreateRecoupReq(type: 'Emergency', remarks: 'Cash ran out'), bookType: BookType.cash, eligibleCount: 1);
      expect(
          () => RecoupValidators.create(CreateRecoupReq(type: 'Regular', refillDate: DateTime(2026, 12, 1)),
              bookType: BookType.cash, eligibleCount: 1, earliestDate: DateTime(2026, 12, 5), today: DateTime(2026, 12, 10)),
          throwsValidation);
    });
  });

  test('controls flag a GL mismatch and overdue cash', () {
    final pool = PoolDetail.fromJson({
      'id': 1,
      'status': 'Active',
      'balance': {'fixedAmount': 1000, 'cashInBox': 900, 'cashWithPeople': 100},
      'policy': {'lowBalanceAlertPercent': 20, 'settlementDueDays': 7},
    });
    final statement = PoolStatement.fromJson({'fixedAmount': 1000, 'imprestAdvanceGlBalance': 1250, 'invariantBalanced': true});
    final checks = ImprestReportUsecases.buildControlChecks(pool, statement, [
      AttentionItem.fromJson({'type': 'OverdueAdvances', 'severity': 'Critical', 'message': '1 overdue', 'count': 1, 'amount': 100}),
    ]);
    AlertLevel level(String code) => checks.firstWhere((c) => c.code == code).level;
    expect(level('INVARIANT'), AlertLevel.ok);
    expect(level('GL_MATCH'), AlertLevel.failed);
    expect(level('OVERDUE'), AlertLevel.critical);
    expect(level('LOW_CASH'), AlertLevel.ok);
  });

  group('against the mock server', () {
    Future<void> start(MockPersona persona, {MockScenario scenario = MockScenario.normal}) async {
      imprestUseMockApi = true;
      await getIt.reset();
      MockImprestServer.reset();
      MockControl.persona.value = persona;
      MockControl.scenario.value = scenario;
      await configureDependencies(GlobalKey<NavigatorState>());
      applyMockSession(getIt<HostSessionStore>());
    }

    test('dropdowns come from the Accounting select endpoints', () async {
      await start(MockPersonas.financeManager);
      final lookups = getIt<ImprestLookupRepository>();
      final assets = (await lookups.fetch(LookupKind.assetAccounts)).fold((f) => throw 'assets: ${f.message}', (v) => v);
      final expenses = (await lookups.fetch(LookupKind.expenseAccounts)).getOrElse(() => throw 'expenses');
      final books = (await lookups.fetch(LookupKind.books)).getOrElse(() => throw 'books');
      expect(assets.map((a) => a.type).toSet(), {'ASSET'});
      expect(expenses.map((a) => a.type).toSet(), {'EXPENSE'});
      expect(books.map((b) => b.bookType).toSet(), {BookType.cash, BookType.bank});
    });

    test('attention excludes the user\'s own records (R1)', () async {
      await start(MockPersonas.custodian);
      final items = (await getIt<ImprestAttentionUsecases>().items()).getOrElse(() => throw 'attention');
      final requests = (await getIt<ImprestRequestRepository>().all()).getOrElse(() => throw 'requests');
      final own = requests.where((r) => r.requesterUserId == MockPersonas.custodian.userId).map((r) => r.id).toSet();
      final toIssue = items.where((i) => i.type == AttentionType.pendingCashRequests).expand((i) => i.relatedIds);
      expect(toIssue.toSet().intersection(own), isEmpty);
      expect(items.first.level, AlertLevel.critical, reason: 'critical alerts come first');
    });

    test('attention on a branch without a pool is empty, not an error', () async {
      await start(MockPersonas.financeManager, scenario: MockScenario.noPool);
      expect((await getIt<ImprestAttentionUsecases>().items()).getOrElse(() => throw 'attention'), isEmpty);
    });

    test('settling your own dues is refused (R1)', () async {
      await start(MockPersonas.financeManager);
      final pool = (await getIt<ImprestPoolUsecases>().getCurrentPool()).getOrElse(() => throw 'pool');
      expect(pool.policy.requireFullCycleClosure, isFalse);
      final repo = getIt<ImprestRequestRepository>();
      final withDues = (await repo.all()).getOrElse(() => throw 'requests').firstWhere((r) => r.pendingDues > 0);
      MockControl.persona.value = MockPersonas.byId(withDues.requesterUserId);
      applyMockSession(getIt<HostSessionStore>());
      final result = await repo.settleDues(withDues.id, withDues.pendingDues, null, 'k-1');
      // The requester may lack imprestcash.create (403 FORBIDDEN); either way it is refused.
      expect(result.isLeft(), isTrue);
    });
  });
}
