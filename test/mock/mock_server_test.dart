import 'package:flutter_test/flutter_test.dart';
import 'package:imprest_cash/mock/mock_imprest_server.dart';
import 'package:imprest_cash/mock/mock_lookup_data.dart';
import 'package:imprest_cash/mock/mock_seed.dart';

// TEMP MOCK tests: delete with lib/mock/.
void main() {
  late MockImprestServer server;

  MockResponse call(String method, String path, int user,
          {Map<String, dynamic>? body, Map<String, String> query = const {}, int branch = mockHeadOfficeBranchId}) =>
      server.handle(method: method, path: '/api/v1/imprest$path', userId: user, branchId: branch, body: body, query: query)
          as MockResponse;

  setUp(() => server = buildSeededMockServer(today: DateTime(2026, 12, 13)));

  test('seeded pool balance parts add up to the fixed amount', () {
    final pool = call('GET', '/pools/current', 7).json! as Map;
    final b = pool['balance'] as Map;
    expect(pool['status'], 'Active');
    expect(b['fixedAmount'], 25000.0);
    expect(b['cashWithPeople'], 2500.0);
    expect(b['pendingDues'], 400.0);
    expect(b['billsNotYetRefilled'], 5900.0);
    expect(b['cashInBox'], 16200.0);
    expect(pool['openChange'], isNotNull);
  });

  test('seed covers every request status', () {
    final list = (call('GET', '/requests', 7).json! as List).cast<Map>();
    final statuses = list.map((r) => r['status']).toSet();
    expect(statuses, containsAll(['Pending', 'Issued', 'Closed', 'Signed', 'Refilled', 'Cancelled']));
  });

  test('new branch has no pool', () {
    final r = call('GET', '/pools/current', 7, branch: mockNewBranchId);
    expect(r.status, 404);
    expect((r.json! as Map)['code'], 'NO_ACTIVE_POOL');
  });

  test('a user cannot issue cash on their own request (R1)', () {
    final own = (call('GET', '/requests', 7, body: null).json! as List)
        .cast<Map>()
        .firstWhere((r) => r['requesterUserId'] == 7 && r['status'] == 'Pending');
    final r = call('POST', '/requests/${own['id']}/issue', 7);
    expect(r.status, 403);
    expect((r.json! as Map)['code'], 'SELF_APPROVAL_FORBIDDEN');
  });

  test('cash handler without pool permission gets 403 on the pool', () {
    final r = call('GET', '/pools/current', 55);
    expect(r.status, 403);
  });

  test('statement closing cash matches the current cash in box', () {
    final pool = call('GET', '/pools/current', 7).json! as Map;
    final s = call('GET', '/pools/${pool['id']}/statement', 7,
        query: {'fromDate': '2026-01-01', 'toDate': '2026-12-31'}).json! as Map;
    expect(s['closingCashInBox'], (pool['balance'] as Map)['cashInBox']);
    expect(s['invariantBalanced'], isTrue);
  });
}
