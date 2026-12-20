// TEMP MOCK: remove during backend integration.
//
// Builds the mock history by replaying real API calls through the mock
// server, so every number (balances, statement, register, audit) is
// consistent. The seed covers every status in the contract:
//   pool Active; changes Approved and Pending; requests Pending, Issued
//   (one overdue), Closed (with and without dues), Signed, Refilled and
//   Cancelled; bills Waiting, Accepted and Returned; refills Posted and
//   Cancelled. The new branch has no pool (NO_ACTIVE_POOL).
import 'dart:convert';

import 'package:imprest_cash/mock/mock_imprest_server.dart';
import 'package:imprest_cash/mock/mock_lookup_data.dart';

const _fm = 7; // Finance Manager
const _custodian = 42; // Ramesh Kumar
const _anita = 55;
const _deepa = 71;
const _arjun = 72;

MockImprestServer buildSeededMockServer({DateTime? today}) {
  final server = MockImprestServer(enforcePermissions: false);
  final base = today ?? DateTime.now();
  var minute = 0;

  void day(int daysAgo) {
    minute = 0;
    server.fixedNow = DateTime(base.year, base.month, base.day, 10).subtract(Duration(days: daysAgo));
  }

  Map<String, dynamic> call(String method, String path, int user, [Map<String, dynamic>? body]) {
    server.fixedNow = server.fixedNow!.add(Duration(minutes: minute += 7));
    final result = server.handle(
      method: method,
      path: '/api/v1/imprest$path',
      userId: user,
      branchId: mockHeadOfficeBranchId,
      body: body,
    );
    if (result is! MockResponse || result.status >= 400) {
      throw StateError('Mock seed step failed: $method $path -> ${result is MockResponse ? result.json : result}');
    }
    return result.json is Map ? Map<String, dynamic>.from(result.json! as Map) : {};
  }

  String date() {
    final d = server.fixedNow!;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  final attachment = [
    {'fileName': 'bill-scan.pdf', 'mimeType': 'application/pdf', 'base64Content': base64Encode(utf8.encode('MOCK-BILL'))}
  ];

  Map<String, dynamic> bill(String number, String usage, List<(String, double)> lines) => {
        'billNumber': number,
        'billDate': date(),
        'usage': usage,
        'place': 'Kochi',
        'certified': true,
        'paperBillReceived': true,
        'lines': [for (final l in lines) {'description': l.$1, 'amount': l.$2}],
        'attachments': attachment,
      };

  int requestFlow(int user, double amount, String purpose, int dept, {String place = 'Kochi Head Office'}) {
    final r = call('POST', '/requests', user, {'amount': amount, 'purpose': purpose, 'departmentCostCentreId': dept, 'place': place});
    return r['id'] as int;
  }

  void issue(int id) {
    call('POST', '/requests/$id/issue', _custodian, {'remarks': 'Handed over in cash'});
    call('PUT', '/requests/$id/receipt', _custodian, {'remarks': 'Signed cash issue voucher received'});
  }

  int addBill(int requestId, int user, String number, String usage, List<(String, double)> lines) =>
      call('POST', '/requests/$requestId/bills', user, bill(number, usage, lines))['id'] as int;

  void accept(int billId, int accountId) =>
      call('PUT', '/bills/$billId/verification', _custodian, {'decision': 'Accept', 'defaultExpenseAccountId': accountId});

  // Pool setup and funding (30 days ago).
  day(30);
  final pool = call('POST', '/pools', _fm, {
    'name': 'Head Office Petty Cash',
    'fixedAmount': 20000,
    'custodianUserId': _custodian,
    'advanceAccountId': 1005,
    'fundingBookId': 12,
    'refillBookId': 12,
    'allowedExpenseAccountIds': [2001, 2002, 2003, 2004, 2005],
  });
  final poolId = pool['id'] as int;
  call('POST', '/pools/$poolId/funding', _fm, {
    'fundingDate': date(),
    'instrumentId': 3,
    'instrumentNumber': 'CHQ-004512',
    'instrumentDate': date(),
    'remarks': 'Initial imprest pool funding',
  });
  call('PUT', '/pools/$poolId/funding/signature', _custodian, {'remarks': 'Cash received and counted'});

  day(29);
  call('PUT', '/pools/$poolId/policy', _fm,
      {'perExpenseLimit': 5000, 'defaultPersonLimit': 10000, 'lowBalanceAlertPercent': 20, 'settlementDueDays': 7});
  call('PUT', '/pools/$poolId/person-limits/$_anita', _fm, {'limitAmount': 6000});

  // REQ-1: full cycle, refilled.
  day(28);
  final r1 = requestFlow(_anita, 3000, 'Purchase printer cartridges and stationery', 14);
  issue(r1);
  day(27);
  final b1 = addBill(r1, _anita, 'INV-8821', 'HP toner and A4 paper', [('HP 12A Toner Cartridge', 1800), ('A4 Copier Paper (2 Reams)', 750)]);
  accept(b1, 2001);
  call('PUT', '/requests/$r1/closure', _anita, {'cashReturned': 450, 'remarks': 'Remaining cash returned'});
  call('PUT', '/requests/$r1/covering-note', _fm, {'remarks': 'Verified all bills'});

  // REQ-2: travel, refilled.
  day(26);
  final r2 = requestFlow(_deepa, 2000, 'Client visit travel to Ernakulam', 15, place: 'Ernakulam');
  issue(r2);
  final b2 = addBill(r2, _deepa, 'TX-1102', 'Taxi fares', [('Taxi to client office', 900), ('Return taxi', 700)]);
  accept(b2, 2003);
  call('PUT', '/requests/$r2/closure', _deepa, {'cashReturned': 400});
  call('PUT', '/requests/$r2/covering-note', _custodian, {'remarks': 'Checked'});

  day(25);
  call('POST', '/pools/$poolId/recoups', _fm, {
    'type': 'Regular',
    'refillDate': date(),
    'instrumentId': 3,
    'instrumentNumber': 'CHQ-004601',
    'instrumentDate': date(),
    'remarks': 'Weekly petty cash recoupment',
  });

  // Increase approved.
  day(20);
  final inc = call('POST', '/pools/$poolId/changes', _custodian,
      {'changeType': 'Increase', 'newAmount': 25000, 'reason': 'Higher monthly travel expenses'});
  call('PUT', '/pools/$poolId/changes/${inc['id']}/decision', _fm, {
    'decision': 'Approve',
    'effectiveDate': date(),
    'instrumentId': 3,
    'instrumentNumber': 'CHQ-004599',
    'instrumentDate': date(),
  });

  // REQ-3: closed with pending dues (partly settled).
  day(15);
  final r3 = requestFlow(_arjun, 4000, 'Warehouse repairs and fittings', 16, place: 'Kalamassery Warehouse');
  issue(r3);
  day(14);
  accept(addBill(r3, _arjun, 'HW-552', 'Plumbing fittings', [('Pipes and joints', 1500)]), 2005);
  accept(addBill(r3, _arjun, 'HW-559', 'Electrical items', [('Switches and wire', 900)]), 2005);
  call('PUT', '/requests/$r3/closure', _arjun, {'cashReturned': 1000, 'remarks': 'Balance to be paid later'});
  day(13);
  call('PUT', '/requests/$r3/settle-dues', _custodian, {'amountPaid': 200, 'remarks': 'Partial settlement received'});

  // REQ-4: closed, waiting for the covering note.
  day(12);
  final r4 = requestFlow(_anita, 2500, 'Team lunch for quarterly review', 14);
  issue(r4);
  accept(addBill(r4, _anita, 'RS-3390', 'Lunch for 12 staff', [('Lunch', 2100), ('Water and snacks', 200)]), 2004);
  call('PUT', '/requests/$r4/closure', _anita, {'cashReturned': 200});

  // REQ-5: issued and overdue; one bill waiting, one returned.
  day(10);
  final r5 = requestFlow(_deepa, 1500, 'Courier and printing for tender documents', 15);
  issue(r5);
  day(9);
  addBill(r5, _deepa, 'PR-7781', 'Tender document printing', [('Printing 4 sets', 700)]);
  final returned = addBill(r5, _deepa, 'CR-0912', 'Courier', [('Courier to Chennai', 400)]);
  call('PUT', '/bills/$returned/verification', _custodian,
      {'decision': 'Return', 'returnReason': 'Bill copy is not readable; attach a clear photo'});

  // REQ-6: signed; its refill was posted then cancelled, so it is ready again.
  day(9);
  final r6 = requestFlow(_deepa, 1200, 'Office plants and pantry supplies', 17);
  issue(r6);
  accept(addBill(r6, _deepa, 'GS-2044', 'Pantry supplies', [('Tea, coffee and sugar', 800), ('Plants', 400)]), 2004);
  call('PUT', '/requests/$r6/closure', _deepa, {'cashReturned': 0});
  call('PUT', '/requests/$r6/covering-note', _fm, {});
  day(8);
  final rec = call('POST', '/pools/$poolId/recoups', _fm, {
    'type': 'Emergency',
    'remarks': 'Cash box empty before the month-end bills',
    'refillDate': date(),
    'instrumentId': 3,
    'instrumentNumber': 'CHQ-004633',
    'instrumentDate': date(),
  });
  call('POST', '/recoups/${rec['id']}/cancel', _fm, {'reason': 'Wrong bank cheque number entered'});

  // REQ-7 and REQ-8: pending (REQ-8 is the Finance Manager's own request).
  day(3);
  requestFlow(_anita, 2000, 'Stationery for new joiners', 14);
  day(2);
  requestFlow(_fm, 1000, 'Bank charges paid in cash', 14);

  // REQ-9: cancelled by its owner. REQ-10: issued, not yet overdue.
  day(1);
  final r9 = requestFlow(_deepa, 800, 'Snacks for client meeting', 15);
  call('DELETE', '/requests/$r9', _deepa, {'reason': 'Meeting moved online'});
  final r10 = requestFlow(_anita, 1000, 'Local conveyance for bank visits', 14);
  issue(r10);

  // A decrease waiting for approval.
  day(0);
  call('POST', '/pools/$poolId/changes', _custodian,
      {'changeType': 'Decrease', 'newAmount': 22000, 'reason': 'Lower spending expected next month'});

  server
    ..fixedNow = null
    ..enforcePermissions = true;
  return server;
}
