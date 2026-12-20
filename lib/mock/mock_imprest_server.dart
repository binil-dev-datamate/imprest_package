// TEMP MOCK: remove during backend integration.
//
// In-memory stand-in for the Imprest API. It returns contract-shaped JSON
// (imprest_frontend_api_contract.md sections 4 and 5) and applies the main
// business rules, so screens can be tried end to end without a backend.
// Nothing in lib/features imports this file; it is reached only through
// MockImprestAdapter, the Dio adapter used when kImprestUseMockApi is true.
import 'dart:convert';
import 'dart:typed_data';

import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/mock/mock_lookup_data.dart';
import 'package:imprest_cash/mock/mock_personas.dart';

/// A response produced by the mock server.
class MockResponse {
  MockResponse.json(this.status, this.json) : bytes = null, contentType = 'application/json';
  MockResponse.bytes(this.bytes, this.contentType) : status = 200, json = null;
  MockResponse.noContent() : status = 204, json = null, bytes = null, contentType = 'application/json';

  final int status;
  final Object? json;
  final Uint8List? bytes;
  final String contentType;
}

/// A PDF the adapter must render (built asynchronously with the pdf package).
class MockPdfSpec {
  MockPdfSpec(this.title, this.number, this.rows, {this.table = const [], this.tableHeader = const []});
  final String title;
  final String number;
  final List<MapEntry<String, String>> rows;
  final List<String> tableHeader;
  final List<List<String>> table;
}

class MockApiError implements Exception {
  MockApiError(this.status, this.code, this.message, [this.details]);
  final int status;
  final String code;
  final String message;
  final Map<String, dynamic>? details;

  Map<String, dynamic> toJson() => {'code': code, 'message': message, 'details': details ?? <String, dynamic>{}};
}

class _Ctx {
  _Ctx(this.userId, this.branchId, this.body, this.query, this.idempotencyKey);
  final int userId;
  final int branchId;
  final Map<String, dynamic> body;
  final Map<String, String> query;
  final String? idempotencyKey;
}

class MockImprestServer {
  MockImprestServer({this.enforcePermissions = true});

  static MockImprestServer? _instance;

  /// Shared server; rebuilt (and re-seeded) by [reset].
  static MockImprestServer get instance => _instance ??= _buildSeeded();

  static void reset() => _instance = null;

  static MockImprestServer Function() seedBuilder = () => MockImprestServer();
  static MockImprestServer _buildSeeded() => seedBuilder();

  /// Permission checks are off while the seed script replays history.
  bool enforcePermissions;

  /// Clock used for dates and timestamps; the seed moves it into the past.
  DateTime? fixedNow;
  DateTime get now => fixedNow ?? DateTime.now();

  /// Extra amount on the advance GL account (the "manual journal" scenario).
  double glDifference = 0;

  final List<Map<String, dynamic>> pools = [];
  final List<Map<String, dynamic>> policies = [];
  final List<Map<String, dynamic>> personLimits = [];
  final List<Map<String, dynamic>> changes = [];
  final List<Map<String, dynamic>> requests = [];
  final List<Map<String, dynamic>> bills = [];
  final List<Map<String, dynamic>> recoups = [];
  final List<Map<String, dynamic>> events = [];
  final List<Map<String, dynamic>> audit = [];
  final Map<int, Uint8List> attachmentBytes = {};
  final Map<String, (String, MockResponse)> _idempotency = {};

  final Map<String, int> _counters = {};
  int _ids = 1000;
  int _journalIds = 88400;

  // ---------------------------------------------------------------------------
  // Entry point
  // ---------------------------------------------------------------------------

  /// Handles one HTTP call. [userId] and [branchId] come from the
  /// Authorization and X-Branch-Id headers.
  Object handle({
    required String method,
    required String path,
    required int userId,
    required int branchId,
    Map<String, String> query = const {},
    Object? body,
    String? idempotencyKey,
  }) {
    final ctx = _Ctx(userId, branchId, body is Map ? Map<String, dynamic>.from(body) : {}, query, idempotencyKey);
    try {
      if (idempotencyKey != null && method != 'GET') {
        final fingerprint = '$method $path ${jsonEncode(ctx.body)}';
        final cached = _idempotency[idempotencyKey];
        if (cached != null) {
          if (cached.$1 != fingerprint) {
            throw MockApiError(409, 'IDEMPOTENCY_KEY_MISMATCH', 'This Idempotency-Key was already used for a different request.');
          }
          return cached.$2;
        }
        final result = _route(method, path, ctx);
        if (result is MockResponse) _idempotency[idempotencyKey] = (fingerprint, result);
        return result;
      }
      return _route(method, path, ctx);
    } on MockApiError catch (e) {
      return MockResponse.json(e.status, e.toJson());
    }
  }

  Object _route(String method, String path, _Ctx ctx) {
    final p = path.replaceFirst(RegExp(r'/+$'), '');
    final seg = p.split('/').where((s) => s.isNotEmpty).toList();

    if (p == '/api/v1/auth/users/permissions' && method == 'GET') {
      return _ok({'permissions': MockPersonas.byId(ctx.userId).permissionNames});
    }
    // Accounting dropdown endpoints, in Accounting's own response shapes.
    if (method == 'GET' && p.endsWith('/select')) {
      final accounting = _accountingSelect(p, ctx);
      if (accounting != null) return accounting;
    }
    if (seg.length < 3 || seg[0] != 'api' || seg[1] != 'v1' || seg[2] != 'imprest') {
      throw MockApiError(404, 'NOT_FOUND', 'Unknown route $path');
    }
    final r = seg.sublist(3);
    int id(int i) => int.tryParse(r[i]) ?? (throw MockApiError(400, 'VALIDATION_ERROR', 'Invalid id ${r[i]}'));
    bool match(String m, List<String> pattern) {
      if (m != method || pattern.length != r.length) return false;
      for (var i = 0; i < pattern.length; i++) {
        if (pattern[i] == '*') continue;
        if (pattern[i] != r[i]) return false;
      }
      return true;
    }

    if (match('GET', ['attention'])) return _attention(ctx);
    // A. Pool
    if (match('GET', ['pools', 'current'])) return _ok(_poolDto(_currentPool(ctx)));
    if (match('POST', ['pools'])) return _createPool(ctx);
    if (match('GET', ['pools', '*'])) return _ok(_poolDto(_pool(ctx, id(1))));
    if (match('POST', ['pools', '*', 'funding'])) return _fundPool(ctx, id(1));
    if (match('PUT', ['pools', '*', 'funding', 'signature'])) return _signFunding(ctx, id(1));
    // B. Policy
    if (match('GET', ['pools', '*', 'policy'])) return _getPolicy(ctx, id(1));
    if (match('PUT', ['pools', '*', 'policy'])) return _updatePolicy(ctx, id(1));
    if (match('PUT', ['pools', '*', 'person-limits', '*'])) return _upsertPersonLimit(ctx, id(1), id(3));
    if (match('DELETE', ['pools', '*', 'person-limits', '*'])) return _deletePersonLimit(ctx, id(1), id(3));
    // C. Changes
    if (match('GET', ['pools', '*', 'changes'])) return _listChanges(ctx, id(1));
    if (match('POST', ['pools', '*', 'changes'])) return _createChange(ctx, id(1));
    if (match('PUT', ['pools', '*', 'changes', '*', 'decision'])) return _decideChange(ctx, id(1), id(3));
    // D. Requests
    if (match('POST', ['requests'])) return _createRequest(ctx);
    if (match('GET', ['requests', 'mine'])) return _myRequests(ctx);
    if (match('GET', ['requests'])) return _allRequests(ctx);
    if (match('GET', ['requests', '*'])) return _ok(_requestDto(_readableRequest(ctx, id(1))));
    if (match('DELETE', ['requests', '*'])) return _cancelRequest(ctx, id(1));
    if (match('POST', ['requests', '*', 'issue'])) return _issue(ctx, id(1));
    if (match('PUT', ['requests', '*', 'receipt'])) return _receipt(ctx, id(1));
    if (match('PUT', ['requests', '*', 'closure'])) return _closure(ctx, id(1));
    if (match('PUT', ['requests', '*', 'settle-dues'])) return _settleDues(ctx, id(1));
    if (match('PUT', ['requests', '*', 'covering-note'])) return _coveringNote(ctx, id(1));
    // E. Bills
    if (match('GET', ['requests', '*', 'bills'])) return _listBills(ctx, id(1));
    if (match('POST', ['requests', '*', 'bills'])) return _submitBill(ctx, id(1));
    if (match('PUT', ['bills', '*'])) return _updateBill(ctx, id(1));
    if (match('DELETE', ['bills', '*'])) return _deleteBill(ctx, id(1));
    if (match('PUT', ['bills', '*', 'verification'])) return _verifyBill(ctx, id(1));
    if (match('GET', ['bills', '*', 'attachments', '*'])) return _attachment(ctx, id(1), id(3));
    // F. Refills
    if (match('GET', ['pools', '*', 'recoups'])) return _listRecoups(ctx, id(1));
    if (match('POST', ['pools', '*', 'recoups'])) return _createRecoup(ctx, id(1));
    if (match('GET', ['recoups', '*'])) return _ok(_recoupDto(_recoup(ctx, id(1), read: true)));
    if (match('POST', ['recoups', '*', 'cancel'])) return _cancelRecoup(ctx, id(1));
    // G. Reports
    if (match('GET', ['pools', '*', 'statement'])) return _statement(ctx, id(1));
    if (match('GET', ['pools', '*', 'register'])) return _register(ctx, id(1));
    if (match('GET', ['pools', '*', 'audit'])) return _auditReport(ctx, id(1));
    if (match('GET', ['vouchers', '*', '*', 'pdf'])) return _voucher(ctx, r[1], id(2));

    throw MockApiError(404, 'NOT_FOUND', 'Unknown route $method $path');
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  MockResponse _ok(Object json) => MockResponse.json(200, json);
  MockResponse _created(Object json) => MockResponse.json(201, json);

  bool _has(_Ctx ctx, ImprestPermission p) =>
      !enforcePermissions || MockPersonas.byId(ctx.userId).permissions.contains(p);

  void _require(_Ctx ctx, ImprestPermission p) {
    if (!_has(ctx, p)) {
      throw MockApiError(403, 'FORBIDDEN', 'You do not have the ${p.wireName} permission.');
    }
  }

  void _notSelf(_Ctx ctx, int? ownerId, String action) {
    if (ownerId == ctx.userId) {
      throw MockApiError(403, 'SELF_APPROVAL_FORBIDDEN', 'You cannot $action your own record.');
    }
  }

  int _nextId() => ++_ids;

  String _number(String prefix) {
    final year = now.year;
    final key = '$prefix-$year';
    final next = (_counters[key] ?? 0) + 1;
    _counters[key] = next;
    return '$prefix-$year-${next.toString().padLeft(4, '0')}';
  }

  String _accountingNumber(String bookType, {bool receipt = false}) {
    final prefix = bookType == 'BANK' ? (receipt ? 'BR' : 'BP') : (receipt ? 'CR' : 'CP');
    final fy = now.month >= 4 ? now.year : now.year - 1;
    final fyLabel = '${(fy % 100).toString().padLeft(2, '0')}${((fy + 1) % 100).toString().padLeft(2, '0')}';
    return _number('$prefix-$fyLabel').replaceFirst('-${now.year}-', '-');
  }

  String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get _today => _date(now);
  String get _stamp => now.toUtc().toIso8601String();

  DateTime? _parseDate(dynamic v) => v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;

  double _num(dynamic v) => v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? 0 : 0);
  double _r(double v) => (v * 100).roundToDouble() / 100;

  String _money(double v) => v.toStringAsFixed(2);

  String? _str(Map<String, dynamic> body, String key) {
    final v = body[key];
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  void _validate(Map<String, String> errors) {
    if (errors.isNotEmpty) {
      throw MockApiError(400, 'VALIDATION_ERROR', errors.values.first, {'fields': errors});
    }
  }

  void _audit(int poolId, _Ctx ctx, String action, String entityType, String reference, String details) {
    audit.add({
      'id': audit.length + 1,
      'poolId': poolId,
      'atUtc': _stamp,
      'userId': ctx.userId,
      'userName': mockUserName(ctx.userId),
      'action': action,
      'entityType': entityType,
      'reference': reference,
      'details': details,
    });
  }

  void _event(int poolId, String type, String reference, String? accountingNumber, String description,
      {double cashIn = 0, double cashOut = 0, String? date}) {
    events.add({
      'poolId': poolId,
      'date': date ?? _today,
      'seq': events.length,
      'eventType': type,
      'referenceNumber': reference,
      'accountingVoucherNumber': accountingNumber,
      'description': description,
      'cashIn': _r(cashIn),
      'cashOut': _r(cashOut),
    });
  }

  // ---------------------------------------------------------------------------
  // Lookups (proposed)
  // ---------------------------------------------------------------------------

  /// Accounting `.../select` endpoints the app uses for dropdowns.
  MockResponse? _accountingSelect(String path, _Ctx ctx) {
    if (path == '/api/v1/book-keeping/accounts/select') {
      final schedule = ctx.query['scheduleTypes']?.toUpperCase();
      return _ok({
        'items': [
          for (final a in mockAccounts)
            if (schedule == null || a['type'].toString().toUpperCase() == schedule)
              {'id': a['id'], 'name': a['name'], 'primaryCode': a['code'], 'scheduleType': a['type'].toString().toUpperCase(), 'isActive': a['isActive']},
        ],
      });
    }
    if (RegExp(r'^/api/v1/book-keeping/branches/\d+/books/select$').hasMatch(path)) return _ok(mockBooks);
    if (path == '/api/v1/book-keeping/cost-centers/select') return _ok(mockCostCentres);
    if (RegExp(r'^/api/v1/book-keeping/\d+/instruments/select$').hasMatch(path)) {
      return _ok([for (final i in mockInstruments) {...i, 'code': i['name'], 'instrumentType': 'BANK'}]);
    }
    if (path == '/api/v1/auth/users/select') return _ok(mockUsers);
    return null;
  }

  // ---------------------------------------------------------------------------
  // A. Pool
  // ---------------------------------------------------------------------------

  Map<String, dynamic>? _branchPool(int branchId) {
    final live = pools.where((p) => p['branchId'] == branchId && p['status'] != 'Closed').toList();
    if (live.isNotEmpty) return live.last;
    final closed = pools.where((p) => p['branchId'] == branchId).toList();
    return closed.isEmpty ? null : closed.last;
  }

  Map<String, dynamic> _currentPool(_Ctx ctx) {
    _require(ctx, ImprestPermission.poolRead);
    final pool = _branchPool(ctx.branchId);
    if (pool == null) {
      throw MockApiError(404, 'NO_ACTIVE_POOL', 'There is no Imprest pool for this branch yet.');
    }
    return pool;
  }

  Map<String, dynamic> _pool(_Ctx ctx, int poolId, {bool read = true}) {
    if (read) _require(ctx, ImprestPermission.poolRead);
    final pool = pools.where((p) => p['id'] == poolId && p['branchId'] == ctx.branchId).firstOrNull;
    if (pool == null) throw MockApiError(404, 'POOL_NOT_FOUND', 'Pool $poolId was not found.');
    return pool;
  }

  Map<String, dynamic> _activePool(_Ctx ctx, int poolId) {
    final pool = _pool(ctx, poolId, read: false);
    if (pool['status'] != 'Active') {
      throw MockApiError(409, 'POOL_NOT_ACTIVE', 'The pool is ${pool['status']}; this action needs an active pool.');
    }
    return pool;
  }

  Map<String, dynamic> _policyOf(int poolId) => policies.firstWhere((p) => p['poolId'] == poolId);

  Map<String, dynamic> balanceOf(Map<String, dynamic> pool) {
    final poolId = pool['id'];
    final reqs = requests.where((r) => r['poolId'] == poolId).toList();
    final fixed = pool['status'] == 'Draft' || pool['status'] == 'Closed' ? 0.0 : _num(pool['fixedAmount']);
    double withPeople = 0, dues = 0, unrefilled = 0;
    var open = 0, duesCount = 0, unsigned = 0, signed = 0;
    for (final r in reqs) {
      switch (r['status']) {
        case 'Pending':
          open++;
        case 'Issued':
          open++;
          withPeople += _num(r['amount']);
        case 'Closed':
          unsigned++;
          unrefilled += _verifiedTotal(r['id'] as int);
          dues += _num(r['pendingDues']);
          if (_num(r['pendingDues']) > 0) duesCount++;
        case 'Signed':
          signed++;
          unrefilled += _verifiedTotal(r['id'] as int);
      }
    }
    final waiting = bills.where((b) => b['status'] == 'Waiting' && reqs.any((r) => r['id'] == b['requestId'])).length;
    final inBox = _r(fixed - withPeople - dues - unrefilled);
    final canClose = pool['status'] == 'Active' && withPeople == 0 && dues == 0 && unrefilled == 0 && open == 0;
    final fyEnd = DateTime(now.month >= 4 ? now.year + 1 : now.year, 3, 31);
    final daysToYearEnd = fyEnd.difference(DateTime(now.year, now.month, now.day)).inDays;
    return {
      'fixedAmount': _r(fixed),
      'cashInBox': inBox,
      'cashWithPeople': _r(withPeople),
      'pendingDues': _r(dues),
      'billsNotYetRefilled': _r(unrefilled),
      'openRequestCount': open,
      'waitingBillCount': waiting,
      'pendingDuesRequestCount': duesCount,
      'unsignedClosedRequestCount': unsigned,
      'unrefilledSignedInvoiceCount': signed,
      'canClose': canClose,
      'yearEndWarning': daysToYearEnd <= 15 && (withPeople > 0 || unrefilled > 0)
          ? 'Financial year ends in $daysToYearEnd days. Refill signed invoices and close open requests before year end.'
          : null,
    };
  }

  double _verifiedTotal(int requestId) => _r(bills
      .where((b) => b['requestId'] == requestId && b['status'] == 'Accepted')
      .fold<double>(0, (s, b) => s + _num(b['total'])));

  Map<String, dynamic> _poolDto(Map<String, dynamic> pool) {
    final policy = _policyOf(pool['id'] as int);
    final open = changes.where((c) => c['poolId'] == pool['id'] && c['status'] == 'Pending').firstOrNull;
    return {
      ...pool,
      'balance': balanceOf(pool),
      'allowedAccounts': [
        for (final id in (pool['allowedExpenseAccountIds'] as List))
          {
            'expenseAccountId': id,
            'accountCode': mockFind(mockAccounts, id)?['code'],
            'accountName': mockFind(mockAccounts, id)?['name'],
            'isActive': mockFind(mockAccounts, id)?['isActive'] ?? false,
          }
      ],
      'policy': {
        'perExpenseLimit': policy['perExpenseLimit'],
        'defaultPersonLimit': policy['defaultPersonLimit'],
        'updatedBy': policy['updatedBy'],
        'updatedAtUtc': policy['updatedAtUtc'],
        'lowBalanceAlertPercent': policy['lowBalanceAlertPercent'],
        'settlementDueDays': policy['settlementDueDays'],
        'requireFullCycleClosure': policy['requireFullCycleClosure'] ?? false,
      },
      'openChange': open == null ? null : _changeDto(open),
    }..remove('allowedExpenseAccountIds');
  }

  MockResponse _createPool(_Ctx ctx) {
    _require(ctx, ImprestPermission.poolCreate);
    final b = ctx.body;
    final name = _str(b, 'name') ?? '';
    final fixed = _num(b['fixedAmount']);
    final custodian = b['custodianUserId'];
    final advance = mockFind(mockAccounts, b['advanceAccountId']);
    final funding = mockFind(mockBooks, b['fundingBookId']);
    final refill = mockFind(mockBooks, b['refillBookId']);
    final allowed = (b['allowedExpenseAccountIds'] as List? ?? const []).toList();
    _validate({
      if (name.length < 3 || name.length > 150) 'name': 'Pool name must be 3 to 150 characters.',
      if (fixed <= 0 || fixed > 999999999999.99) 'fixedAmount': 'Fixed amount must be more than zero.',
      if (custodian is! int || custodian < 1) 'custodianUserId': 'Choose the custodian.',
      if (advance == null || advance['type'] != 'Asset') 'advanceAccountId': 'Choose an active asset account for the advance.',
      if (funding == null) 'fundingBookId': 'Choose the funding book.',
      if (refill == null) 'refillBookId': 'Choose the refill book.',
      if (allowed.isEmpty) 'allowedExpenseAccountIds': 'Choose at least one expense account.',
    });
    for (final a in allowed) {
      final acc = mockFind(mockAccounts, a);
      if (acc == null || acc['type'] != 'Expense' || acc['isActive'] != true) {
        throw MockApiError(400, 'VALIDATION_ERROR', 'Account $a is not an active expense account.',
            {'fields': {'allowedExpenseAccountIds': 'Account $a is not an active expense account.'}});
      }
    }
    final existing = _branchPool(ctx.branchId);
    if (existing != null && existing['status'] != 'Closed') {
      throw MockApiError(409, 'POOL_ALREADY_EXISTS', 'This branch already has an Imprest pool (${existing['name']}).');
    }
    final id = _nextId();
    final pool = <String, dynamic>{
      'id': id,
      'companyId': mockCompanyId,
      'branchId': ctx.branchId,
      'name': name,
      'fixedAmount': _r(fixed),
      'status': 'Draft',
      'currencyCode': 'INR',
      'currencySymbol': '₹',
      'decimalPrecision': 2,
      'custodianUserId': custodian,
      'custodianName': mockUserName(custodian as int),
      'advanceAccountId': advance!['id'],
      'advanceAccountName': advance['name'],
      'fundingBookId': funding!['id'],
      'fundingBookName': funding['name'],
      'fundingBookType': funding['bookType'],
      'refillBookId': refill!['id'],
      'refillBookName': refill['name'],
      'refillBookType': refill['bookType'],
      'fundingVoucherNumber': null,
      'fundingDate': null,
      'fundingInstrumentId': null,
      'fundingInstrumentNumber': null,
      'fundingInstrumentDate': null,
      'fundingJournalId': null,
      'fundingAccountingVoucherNumber': null,
      'fundedBy': null,
      'fundedAtUtc': null,
      'custodianSignedBy': null,
      'custodianSignedAtUtc': null,
      'allowedExpenseAccountIds': allowed,
      'createdAtUtc': _stamp,
      'updatedAtUtc': _stamp,
    };
    pools.add(pool);
    policies.add({
      'poolId': id,
      'perExpenseLimit': 5000.0,
      'defaultPersonLimit': 10000.0,
      'lowBalanceAlertPercent': 20,
      'settlementDueDays': 7,
      'requireFullCycleClosure': false,
      'updatedBy': ctx.userId,
      'updatedAtUtc': _stamp,
    });
    _audit(id, ctx, 'Pool created', 'Pool', name, 'Fixed amount ${_money(fixed)}, custodian ${pool['custodianName']}');
    return _created(_poolDto(pool));
  }

  void _instrumentRules(String bookType, Map<String, dynamic> b) {
    final hasAny = b['instrumentId'] != null || _str(b, 'instrumentNumber') != null || b['instrumentDate'] != null;
    if (bookType == 'BANK') {
      _validate({
        if (b['instrumentId'] == null) 'instrumentId': 'Choose the instrument for a bank book.',
        if (_str(b, 'instrumentNumber') == null) 'instrumentNumber': 'Enter the instrument number.',
        if (b['instrumentDate'] == null) 'instrumentDate': 'Enter the instrument date.',
      });
    } else if (hasAny) {
      throw MockApiError(400, 'VALIDATION_ERROR', 'Instrument details are only for bank books.');
    }
  }

  MockResponse _fundPool(_Ctx ctx, int poolId) {
    _require(ctx, ImprestPermission.poolCreate);
    final pool = _pool(ctx, poolId, read: false);
    if (pool['status'] != 'Draft') {
      throw MockApiError(409, 'POOL_NOT_DRAFT', 'The pool is already funded.');
    }
    final b = ctx.body;
    _instrumentRules(pool['fundingBookType'] as String, b);
    final date = _str(b, 'fundingDate') ?? _today;
    final number = _number('FND');
    final accNo = _accountingNumber(pool['fundingBookType'] as String);
    pool
      ..['status'] = 'AwaitingCustodianSignature'
      ..['fundingVoucherNumber'] = number
      ..['fundingDate'] = date
      ..['fundingInstrumentId'] = b['instrumentId']
      ..['fundingInstrumentNumber'] = _str(b, 'instrumentNumber')
      ..['fundingInstrumentDate'] = b['instrumentDate']
      ..['fundingJournalId'] = ++_journalIds
      ..['fundingAccountingVoucherNumber'] = accNo
      ..['fundingRemarks'] = _str(b, 'remarks')
      ..['fundedBy'] = ctx.userId
      ..['fundedAtUtc'] = _stamp
      ..['updatedAtUtc'] = _stamp;
    _event(poolId, 'Funding', number, accNo, 'Pool funded from ${pool['fundingBookName']}',
        cashIn: _num(pool['fixedAmount']), date: date);
    _audit(poolId, ctx, 'Pool funded', 'Pool', number, 'Journal $accNo for ${_money(_num(pool['fixedAmount']))}');
    return _ok(_poolDto(pool));
  }

  MockResponse _signFunding(_Ctx ctx, int poolId) {
    final pool = _pool(ctx, poolId, read: false);
    if (pool['custodianUserId'] != ctx.userId) {
      throw MockApiError(403, 'FORBIDDEN', 'Only the custodian (${pool['custodianName']}) can sign for the cash.');
    }
    if (pool['status'] != 'AwaitingCustodianSignature') {
      throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'The pool is not waiting for the custodian signature.');
    }
    pool
      ..['status'] = 'Active'
      ..['custodianSignedBy'] = ctx.userId
      ..['custodianSignedAtUtc'] = _stamp
      ..['updatedAtUtc'] = _stamp;
    _audit(poolId, ctx, 'Custodian signed', 'Pool', pool['fundingVoucherNumber'] as String, _str(ctx.body, 'remarks') ?? 'Cash received');
    return _ok(_poolDto(pool));
  }

  // ---------------------------------------------------------------------------
  // B. Policy
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _policyDto(Map<String, dynamic> pool) {
    final policy = _policyOf(pool['id'] as int);
    return {
      'poolId': pool['id'],
      'currencyCode': pool['currencyCode'],
      'decimalPrecision': pool['decimalPrecision'],
      ...policy,
      'personLimits': personLimits.where((l) => l['poolId'] == pool['id']).toList(),
    };
  }

  MockResponse _getPolicy(_Ctx ctx, int poolId) {
    _require(ctx, ImprestPermission.policyRead);
    return _ok(_policyDto(_pool(ctx, poolId, read: false)));
  }

  MockResponse _updatePolicy(_Ctx ctx, int poolId) {
    _require(ctx, ImprestPermission.policyUpdate);
    final pool = _pool(ctx, poolId, read: false);
    if (pool['status'] == 'Closed') throw MockApiError(409, 'POOL_NOT_ACTIVE', 'The pool is closed; its policy cannot change.');
    final b = ctx.body;
    final perExpense = _num(b['perExpenseLimit']);
    final perPerson = _num(b['defaultPersonLimit']);
    final lowPct = b['lowBalanceAlertPercent'];
    final dueDays = b['settlementDueDays'];
    _validate({
      if (perExpense <= 0) 'perExpenseLimit': 'Per-expense limit must be more than zero.',
      if (perPerson <= 0) 'defaultPersonLimit': 'Default person limit must be more than zero.',
      if (perExpense > perPerson) 'perExpenseLimit': 'Per-expense limit cannot be more than the person limit.',
      if (perPerson > _num(pool['fixedAmount'])) 'defaultPersonLimit': 'Person limit cannot be more than the pool fixed amount.',
      if (lowPct != null && (_num(lowPct) < 1 || _num(lowPct) > 100)) 'lowBalanceAlertPercent': 'Low cash alert must be 1 to 100 percent.',
      if (dueDays != null && (_num(dueDays) < 1 || _num(dueDays) > 90)) 'settlementDueDays': 'Settlement days must be 1 to 90.',
    });
    final policy = _policyOf(poolId);
    final before = '${_money(_num(policy['perExpenseLimit']))} / ${_money(_num(policy['defaultPersonLimit']))}';
    policy
      ..['perExpenseLimit'] = _r(perExpense)
      ..['defaultPersonLimit'] = _r(perPerson)
      ..['updatedBy'] = ctx.userId
      ..['updatedAtUtc'] = _stamp;
    if (lowPct != null) policy['lowBalanceAlertPercent'] = _num(lowPct).round();
    if (dueDays != null) policy['settlementDueDays'] = _num(dueDays).round();
    if (b['requireFullCycleClosure'] is bool) policy['requireFullCycleClosure'] = b['requireFullCycleClosure'];
    _audit(poolId, ctx, 'Policy changed', 'Policy', pool['name'] as String,
        'Limits $before → ${_money(perExpense)} / ${_money(perPerson)}');
    return _ok(_policyDto(pool));
  }

  MockResponse _upsertPersonLimit(_Ctx ctx, int poolId, int userId) {
    _require(ctx, ImprestPermission.policyUpdate);
    _notSelf(ctx, userId, 'set the limit on');
    final pool = _pool(ctx, poolId, read: false);
    final amount = _num(ctx.body['limitAmount']);
    _validate({
      if (amount <= 0) 'limitAmount': 'Limit must be more than zero.',
      if (amount > _num(pool['fixedAmount'])) 'limitAmount': 'Limit cannot be more than the pool fixed amount.',
    });
    if (mockFind(mockUsers, userId) == null) throw MockApiError(400, 'VALIDATION_ERROR', 'User $userId was not found.');
    var limit = personLimits.where((l) => l['poolId'] == poolId && l['userId'] == userId).firstOrNull;
    final before = limit?['limitAmount'];
    if (limit == null) {
      limit = {'id': _nextId(), 'poolId': poolId, 'userId': userId, 'userName': mockUserName(userId)};
      personLimits.add(limit);
    }
    limit
      ..['limitAmount'] = _r(amount)
      ..['setBy'] = ctx.userId
      ..['setAtUtc'] = _stamp;
    _audit(poolId, ctx, 'Person limit set', 'PersonLimit', mockUserName(userId),
        '${before == null ? 'Default' : _money(_num(before))} → ${_money(amount)}');
    return _ok(limit);
  }

  MockResponse _deletePersonLimit(_Ctx ctx, int poolId, int userId) {
    _require(ctx, ImprestPermission.policyUpdate);
    _notSelf(ctx, userId, 'remove the limit on');
    _pool(ctx, poolId, read: false);
    final removed = personLimits.where((l) => l['poolId'] == poolId && l['userId'] == userId).toList();
    if (removed.isEmpty) throw MockApiError(404, 'PERSON_LIMIT_NOT_FOUND', 'No limit is set for this person.');
    personLimits.removeWhere((l) => l['poolId'] == poolId && l['userId'] == userId);
    _audit(poolId, ctx, 'Person limit removed', 'PersonLimit', mockUserName(userId), 'Back to the default limit');
    return MockResponse.noContent();
  }

  // ---------------------------------------------------------------------------
  // C. Changes
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _changeDto(Map<String, dynamic> c) => Map<String, dynamic>.from(c);

  MockResponse _listChanges(_Ctx ctx, int poolId) {
    _require(ctx, ImprestPermission.poolRead);
    _pool(ctx, poolId, read: false);
    final status = ctx.query['status'];
    final list = changes
        .where((c) => c['poolId'] == poolId && (status == null || c['status'] == status))
        .toList()
        .reversed
        .map(_changeDto)
        .toList();
    return _ok(list);
  }

  MockResponse _createChange(_Ctx ctx, int poolId) {
    _require(ctx, ImprestPermission.poolUpdate);
    final pool = _activePool(ctx, poolId);
    if (changes.any((c) => c['poolId'] == poolId && c['status'] == 'Pending')) {
      throw MockApiError(409, 'POOL_CHANGE_ALREADY_PENDING', 'A pool change is already waiting for approval.');
    }
    final b = ctx.body;
    final type = _str(b, 'changeType');
    final fixed = _num(pool['fixedAmount']);
    var newAmount = _num(b['newAmount']);
    final reason = _str(b, 'reason') ?? '';
    final balance = balanceOf(pool);
    _validate({
      if (!['Increase', 'Decrease', 'Close'].contains(type)) 'changeType': 'Choose Increase, Decrease or Close.',
      if (reason.length < 3) 'reason': 'Enter the reason (at least 3 characters).',
      if (type == 'Increase' && newAmount <= fixed) 'newAmount': 'New amount must be more than ${_money(fixed)}.',
      if (type == 'Decrease' && (newAmount <= 0 || newAmount >= fixed)) 'newAmount': 'New amount must be between 0 and ${_money(fixed)}.',
    });
    if (type == 'Close') {
      newAmount = 0;
      if (balance['canClose'] != true) {
        throw MockApiError(422, 'POOL_CANNOT_CLOSE',
            'The pool can be closed only when no cash is with people, no dues are pending and every invoice is refilled.', {
          'cashWithPeople': balance['cashWithPeople'],
          'pendingDues': balance['pendingDues'],
          'billsNotYetRefilled': balance['billsNotYetRefilled'],
        });
      }
    }
    if (type == 'Decrease' && fixed - newAmount > _num(balance['cashInBox'])) {
      throw MockApiError(422, 'INSUFFICIENT_CASH_IN_BOX',
          'Only ${_money(_num(balance['cashInBox']))} is in the box; cannot reduce by ${_money(fixed - newAmount)}.',
          {'available': balance['cashInBox'], 'requested': _r(fixed - newAmount)});
    }
    final change = <String, dynamic>{
      'id': _nextId(),
      'poolId': poolId,
      'changeType': type,
      'oldAmount': fixed,
      'newAmount': _r(newAmount),
      'differenceAmount': _r(newAmount - fixed),
      'reason': reason,
      'voucherNumber': null,
      'effectiveDate': null,
      'instrumentId': b['instrumentId'],
      'instrumentNumber': _str(b, 'instrumentNumber'),
      'instrumentDate': b['instrumentDate'],
      'status': 'Pending',
      'requestedBy': ctx.userId,
      'requestedByName': mockUserName(ctx.userId),
      'requestedAtUtc': _stamp,
      'approvedBy': null,
      'approvedByName': null,
      'approvedAtUtc': null,
      'rejectionReason': null,
      'journalId': null,
      'accountingVoucherNumber': null,
    };
    changes.add(change);
    _audit(poolId, ctx, 'Change requested', 'PoolChange', type!, '${_money(fixed)} → ${_money(newAmount)}: $reason');
    return _created(_changeDto(change));
  }

  MockResponse _decideChange(_Ctx ctx, int poolId, int changeId) {
    _require(ctx, ImprestPermission.poolApproval);
    final pool = _activePool(ctx, poolId);
    final change = changes.where((c) => c['id'] == changeId && c['poolId'] == poolId).firstOrNull;
    if (change == null) throw MockApiError(404, 'POOL_CHANGE_NOT_FOUND', 'Change $changeId was not found.');
    if (change['status'] != 'Pending') throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'This change is already ${change['status']}.');
    _notSelf(ctx, change['requestedBy'] as int, 'approve');
    final b = ctx.body;
    final decision = _str(b, 'decision');
    if (decision == 'Reject') {
      final reason = _str(b, 'rejectionReason') ?? '';
      _validate({if (reason.length < 3) 'rejectionReason': 'Enter the rejection reason (at least 3 characters).'});
      change
        ..['status'] = 'Rejected'
        ..['rejectionReason'] = reason
        ..['approvedBy'] = ctx.userId
        ..['approvedByName'] = mockUserName(ctx.userId)
        ..['approvedAtUtc'] = _stamp;
      _audit(poolId, ctx, 'Change rejected', 'PoolChange', change['changeType'] as String, reason);
      return _ok(_changeDto(change));
    }
    if (decision != 'Approve') {
      _validate({'decision': 'Choose Approve or Reject.'});
    }
    final bookType = pool['fundingBookType'] as String;
    final merged = {
      'instrumentId': b['instrumentId'] ?? change['instrumentId'],
      'instrumentNumber': _str(b, 'instrumentNumber') ?? change['instrumentNumber'],
      'instrumentDate': b['instrumentDate'] ?? change['instrumentDate'],
    };
    _instrumentRules(bookType, merged);
    final balance = balanceOf(pool);
    final type = change['changeType'] as String;
    final diff = _num(change['differenceAmount']);
    if (type == 'Close' && balance['canClose'] != true) {
      throw MockApiError(422, 'POOL_CANNOT_CLOSE', 'The pool can no longer be closed; new cash or invoices are open.');
    }
    if (diff < 0 && -diff > _num(balance['cashInBox'])) {
      throw MockApiError(422, 'INSUFFICIENT_CASH_IN_BOX',
          'Only ${_money(_num(balance['cashInBox']))} is in the box; cannot return ${_money(-diff)}.');
    }
    final date = _str(b, 'effectiveDate') ?? _today;
    final number = _number('CHG');
    final accNo = _accountingNumber(bookType, receipt: diff < 0);
    change
      ..addAll(merged)
      ..['status'] = 'Approved'
      ..['voucherNumber'] = number
      ..['effectiveDate'] = date
      ..['approvedBy'] = ctx.userId
      ..['approvedByName'] = mockUserName(ctx.userId)
      ..['approvedAtUtc'] = _stamp
      ..['journalId'] = ++_journalIds
      ..['accountingVoucherNumber'] = accNo;
    pool['fixedAmount'] = change['newAmount'];
    pool['updatedAtUtc'] = _stamp;
    if (type == 'Close') pool['status'] = 'Closed';
    _event(poolId, type, number, accNo, '$type: ${change['reason']}',
        cashIn: diff > 0 ? diff : 0, cashOut: diff < 0 ? -diff : 0, date: date);
    _audit(poolId, ctx, 'Change approved', 'PoolChange', number, '$type to ${_money(_num(change['newAmount']))}, journal $accNo');
    return _ok(_changeDto(change));
  }

  // ---------------------------------------------------------------------------
  // D. Requests
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _requestDto(Map<String, dynamic> r) => Map<String, dynamic>.from(r)..remove('closeRemarks');

  Map<String, dynamic> _request(_Ctx ctx, int requestId) {
    final r = requests.where((r) => r['id'] == requestId && r['branchId'] == ctx.branchId).firstOrNull;
    if (r == null) throw MockApiError(404, 'REQUEST_NOT_FOUND', 'Request $requestId was not found.');
    return r;
  }

  bool _canOpenAny(_Ctx ctx) =>
      _has(ctx, ImprestPermission.requestRead) ||
      _has(ctx, ImprestPermission.cashCreate) ||
      _has(ctx, ImprestPermission.billApproval) ||
      _has(ctx, ImprestPermission.coveringApproval);

  Map<String, dynamic> _readableRequest(_Ctx ctx, int requestId) {
    final r = _request(ctx, requestId);
    final isOwner = r['requesterUserId'] == ctx.userId && _has(ctx, ImprestPermission.requestCreate);
    if (!isOwner && !_canOpenAny(ctx)) {
      throw MockApiError(403, 'FORBIDDEN', 'You can open only your own requests.');
    }
    return r;
  }

  Map<String, dynamic> _ownRequest(_Ctx ctx, int requestId) {
    _require(ctx, ImprestPermission.requestCreate);
    final r = _request(ctx, requestId);
    if (r['requesterUserId'] != ctx.userId) {
      throw MockApiError(403, 'FORBIDDEN', 'Only the person who raised this request can do this.');
    }
    return r;
  }

  void _status(Map<String, dynamic> r, List<String> allowed, String action) {
    if (!allowed.contains(r['status'])) {
      throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'Cannot $action: the request is ${r['status']}.');
    }
  }

  double _personLimit(int poolId, int userId) {
    final own = personLimits.where((l) => l['poolId'] == poolId && l['userId'] == userId).firstOrNull;
    return _num(own?['limitAmount'] ?? _policyOf(poolId)['defaultPersonLimit']);
  }

  double _outstanding(int poolId, int userId, {int? excludeId}) => requests
      .where((r) => r['poolId'] == poolId && r['requesterUserId'] == userId && r['id'] != excludeId)
      .fold<double>(0, (s, r) {
    if (r['status'] == 'Pending' || r['status'] == 'Issued') return s + _num(r['amount']);
    if (r['status'] == 'Closed') return s + _num(r['pendingDues']);
    return s;
  });

  bool _hasDues(int poolId, int userId) => requests.any((r) =>
      r['poolId'] == poolId && r['requesterUserId'] == userId && r['status'] == 'Closed' && _num(r['pendingDues']) > 0);

  MockResponse _createRequest(_Ctx ctx) {
    _require(ctx, ImprestPermission.requestCreate);
    final pool = _branchPool(ctx.branchId);
    if (pool == null || pool['status'] != 'Active') {
      throw MockApiError(404, 'NO_ACTIVE_POOL', 'There is no active Imprest pool for this branch.');
    }
    final poolId = pool['id'] as int;
    final b = ctx.body;
    final amount = _num(b['amount']);
    final purpose = _str(b, 'purpose') ?? '';
    final dept = mockFind(mockCostCentres, b['departmentCostCentreId']);
    _validate({
      if (amount <= 0) 'amount': 'Amount must be more than zero.',
      if (purpose.length < 3) 'purpose': 'Enter the purpose (at least 3 characters).',
      if (dept == null) 'departmentCostCentreId': 'Choose the department.',
    });
    if (_hasDues(poolId, ctx.userId)) {
      throw MockApiError(422, 'PENDING_DUES_EXIST', 'Settle your pending dues before asking for new cash.');
    }
    final limit = _personLimit(poolId, ctx.userId);
    final outstanding = _outstanding(poolId, ctx.userId);
    if (outstanding + amount > limit) {
      throw MockApiError(422, 'PERSON_LIMIT_EXCEEDED',
          'Your limit is ${_money(limit)} and ${_money(outstanding)} is already open; you can ask for up to ${_money(limit - outstanding)}.',
          {'limit': limit, 'outstanding': _r(outstanding), 'requested': amount});
    }
    final r = <String, dynamic>{
      'id': _nextId(),
      'companyId': mockCompanyId,
      'branchId': ctx.branchId,
      'number': _number('REQ'),
      'poolId': poolId,
      'requesterUserId': ctx.userId,
      'requesterName': mockUserName(ctx.userId),
      'amount': _r(amount),
      'purpose': purpose,
      'departmentCostCentreId': dept!['id'],
      'departmentName': dept['name'],
      'place': _str(b, 'place'),
      'requestDate': _today,
      'status': 'Pending',
      'issuedBy': null,
      'issuedByName': null,
      'issuedAtUtc': null,
      'issuedDate': null,
      'voucherNumber': null,
      'receivedSignedAtUtc': null,
      'receiptRecordedBy': null,
      'cashReturned': 0.0,
      'pendingDues': 0.0,
      'closedAtUtc': null,
      'closureNumber': null,
      'signedBy': null,
      'signedByName': null,
      'signedAtUtc': null,
      'recoupId': null,
      'cancelledAtUtc': null,
      'cancelReason': null,
      'createdAtUtc': _stamp,
      'updatedAtUtc': _stamp,
    };
    requests.add(r);
    _audit(poolId, ctx, 'Request raised', 'Request', r['number'] as String, '${_money(amount)} for $purpose');
    return _created(_requestDto(r));
  }

  List<Map<String, dynamic>> _filterRequests(Iterable<Map<String, dynamic>> list, Map<String, String> q) {
    final status = q['status'];
    final requester = int.tryParse(q['requesterUserId'] ?? '');
    final poolId = int.tryParse(q['poolId'] ?? '');
    return list
        .where((r) => status == null || r['status'] == status)
        .where((r) => requester == null || r['requesterUserId'] == requester)
        .where((r) => poolId == null || r['poolId'] == poolId)
        .toList()
        .reversed
        .map(_requestDto)
        .toList();
  }

  MockResponse _myRequests(_Ctx ctx) {
    _require(ctx, ImprestPermission.requestCreate);
    return _ok(_filterRequests(
        requests.where((r) => r['branchId'] == ctx.branchId && r['requesterUserId'] == ctx.userId), ctx.query));
  }

  MockResponse _allRequests(_Ctx ctx) {
    if (!_canOpenAny(ctx)) _require(ctx, ImprestPermission.requestRead);
    return _ok(_filterRequests(requests.where((r) => r['branchId'] == ctx.branchId), ctx.query));
  }

  MockResponse _cancelRequest(_Ctx ctx, int requestId) {
    final r = _ownRequest(ctx, requestId);
    _status(r, ['Pending'], 'cancel');
    r
      ..['status'] = 'Cancelled'
      ..['cancelledAtUtc'] = _stamp
      ..['cancelReason'] = _str(ctx.body, 'reason')
      ..['updatedAtUtc'] = _stamp;
    _audit(r['poolId'] as int, ctx, 'Request cancelled', 'Request', r['number'] as String, r['cancelReason']?.toString() ?? '');
    return _ok(_requestDto(r));
  }

  MockResponse _issue(_Ctx ctx, int requestId) {
    _require(ctx, ImprestPermission.cashCreate);
    final r = _request(ctx, requestId);
    _status(r, ['Pending'], 'issue cash');
    _notSelf(ctx, r['requesterUserId'] as int, 'issue cash on');
    final pool = _activePool(ctx, r['poolId'] as int);
    if (_hasDues(pool['id'] as int, r['requesterUserId'] as int)) {
      throw MockApiError(422, 'PENDING_DUES_EXIST', '${r['requesterName']} has pending dues; settle them first.');
    }
    final inBox = _num(balanceOf(pool)['cashInBox']);
    final amount = _num(r['amount']);
    if (amount > inBox) {
      throw MockApiError(422, 'INSUFFICIENT_CASH_IN_BOX',
          'Pool has only ${_money(inBox)} cash in box; cannot issue ${_money(amount)}.', {'available': inBox, 'requested': amount});
    }
    final number = _number('CIV');
    r
      ..['status'] = 'Issued'
      ..['issuedBy'] = ctx.userId
      ..['issuedByName'] = mockUserName(ctx.userId)
      ..['issuedAtUtc'] = _stamp
      ..['issuedDate'] = _today
      ..['voucherNumber'] = number
      ..['updatedAtUtc'] = _stamp;
    _event(pool['id'] as int, 'CashIssued', number, null, 'Cash to ${r['requesterName']} (${r['number']})', cashOut: amount);
    _audit(pool['id'] as int, ctx, 'Cash issued', 'Request', r['number'] as String, '${_money(amount)} on $number');
    return _ok(_requestDto(r));
  }

  MockResponse _receipt(_Ctx ctx, int requestId) {
    _require(ctx, ImprestPermission.cashCreate);
    final r = _request(ctx, requestId);
    _status(r, ['Issued'], 'record the signed voucher');
    if (r['receivedSignedAtUtc'] != null) {
      throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'The signed voucher is already recorded.');
    }
    r
      ..['receivedSignedAtUtc'] = _stamp
      ..['receiptRecordedBy'] = ctx.userId
      ..['updatedAtUtc'] = _stamp;
    _audit(r['poolId'] as int, ctx, 'Signed voucher recorded', 'Request', r['voucherNumber'] as String, _str(ctx.body, 'remarks') ?? '');
    return _ok(_requestDto(r));
  }

  MockResponse _closure(_Ctx ctx, int requestId) {
    final r = _ownRequest(ctx, requestId);
    _status(r, ['Issued'], 'close');
    final open = bills.where((b) => b['requestId'] == requestId && (b['status'] == 'Waiting' || b['status'] == 'Returned')).length;
    if (open > 0) {
      throw MockApiError(422, 'WAITING_BILLS_EXIST', '$open bill(s) are still waiting or returned. Fix or delete them first.', {'openBills': open});
    }
    final returned = _num(ctx.body['cashReturned']);
    final verified = _verifiedTotal(requestId);
    final amount = _num(r['amount']);
    _validate({if (returned < 0) 'cashReturned': 'Cash returned cannot be negative.'});
    if (returned + verified > amount + 0.001) {
      throw MockApiError(422, 'OVERPAYMENT_NOT_ALLOWED',
          'Bills ${_money(verified)} plus cash returned ${_money(returned)} is more than the ${_money(amount)} taken.');
    }
    final dues = _r(amount - verified - returned);
    final number = _number('CLN');
    r
      ..['status'] = 'Closed'
      ..['cashReturned'] = _r(returned)
      ..['pendingDues'] = dues
      ..['closedAtUtc'] = _stamp
      ..['closureNumber'] = number
      ..['closeRemarks'] = _str(ctx.body, 'remarks')
      ..['updatedAtUtc'] = _stamp;
    if (returned > 0) {
      _event(r['poolId'] as int, 'CashReturned', number, null, 'Unused cash from ${r['requesterName']} (${r['number']})', cashIn: returned);
    }
    _audit(r['poolId'] as int, ctx, 'Request closed', 'Request', r['number'] as String,
        'Bills ${_money(verified)}, returned ${_money(returned)}, dues ${_money(dues)}');
    return _ok(_requestDto(r));
  }

  MockResponse _settleDues(_Ctx ctx, int requestId) {
    _require(ctx, ImprestPermission.cashCreate);
    final r = _request(ctx, requestId);
    _notSelf(ctx, r['requesterUserId'] as int?, 'settle dues on');
    _status(r, ['Closed'], 'settle dues');
    final dues = _num(r['pendingDues']);
    final paid = _num(ctx.body['amountPaid']);
    if (dues <= 0) throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'This request has no pending dues.');
    _validate({
      if (paid <= 0) 'amountPaid': 'Amount paid must be more than zero.',
      if (paid > dues + 0.001) 'amountPaid': 'Amount paid cannot be more than the ${_money(dues)} due.',
    });
    r
      ..['pendingDues'] = _r(dues - paid)
      ..['cashReturned'] = _r(_num(r['cashReturned']) + paid)
      ..['updatedAtUtc'] = _stamp;
    _event(r['poolId'] as int, 'DuesSettled', r['closureNumber'] as String, null, 'Dues paid by ${r['requesterName']} (${r['number']})', cashIn: paid);
    _audit(r['poolId'] as int, ctx, 'Dues settled', 'Request', r['number'] as String, '${_money(paid)} paid, ${_money(dues - paid)} left');
    return _ok(_requestDto(r));
  }

  MockResponse _coveringNote(_Ctx ctx, int requestId) {
    _require(ctx, ImprestPermission.coveringApproval);
    final r = _request(ctx, requestId);
    _status(r, ['Closed'], 'sign the covering note');
    _notSelf(ctx, r['requesterUserId'] as int, 'sign the covering note on');
    if (_num(r['pendingDues']) > 0) {
      throw MockApiError(422, 'PENDING_DUES_EXIST', '${_money(_num(r['pendingDues']))} is still due; settle it before signing.');
    }
    r
      ..['status'] = 'Signed'
      ..['signedBy'] = ctx.userId
      ..['signedByName'] = mockUserName(ctx.userId)
      ..['signedAtUtc'] = _stamp
      ..['updatedAtUtc'] = _stamp;
    _audit(r['poolId'] as int, ctx, 'Covering note signed', 'Request', r['closureNumber'] as String, _str(ctx.body, 'remarks') ?? '');
    return _ok(_requestDto(r));
  }

  // ---------------------------------------------------------------------------
  // E. Bills
  // ---------------------------------------------------------------------------

  static const _allowedMime = {'image/jpeg', 'image/png', 'image/webp', 'application/pdf'};

  MockResponse _listBills(_Ctx ctx, int requestId) {
    _readableRequest(ctx, requestId);
    return _ok(bills.where((b) => b['requestId'] == requestId).map((b) => Map<String, dynamic>.from(b)).toList());
  }

  List<Map<String, dynamic>> _attachments(List raw, {required bool required}) {
    if (required && raw.isEmpty) {
      throw MockApiError(400, 'VALIDATION_ERROR', 'Attach at least one photo or PDF of the bill.');
    }
    final result = <Map<String, dynamic>>[];
    for (final a in raw.whereType<Map>()) {
      final name = a['fileName']?.toString() ?? 'file';
      final mime = a['mimeType']?.toString() ?? '';
      if (!_allowedMime.contains(mime)) {
        throw MockApiError(400, 'UNSUPPORTED_FILE_TYPE', '$name is not a JPEG, PNG, WebP or PDF file.');
      }
      Uint8List bytes;
      try {
        bytes = base64Decode(a['base64Content']?.toString() ?? '');
      } on FormatException {
        throw MockApiError(400, 'VALIDATION_ERROR', '$name could not be read.');
      }
      if (bytes.length > 10 * 1024 * 1024) {
        throw MockApiError(400, 'FILE_TOO_LARGE', '$name is larger than 10 MB.');
      }
      if (name.toLowerCase().contains('virus')) {
        throw MockApiError(422, 'MALWARE_DETECTED', '$name failed the virus scan.');
      }
      final id = _nextId();
      attachmentBytes[id] = bytes;
      result.add({
        'id': id,
        'fileName': name,
        'mimeType': mime,
        'sizeBytes': bytes.length,
        'sha256': 'mock${id.toRadixString(16).padLeft(12, '0')}',
        'scannedAtUtc': _stamp,
      });
    }
    return result;
  }

  ({List<Map<String, dynamic>> lines, double total}) _billFields(_Ctx ctx, Map<String, dynamic> r) {
    final b = ctx.body;
    final rawLines = (b['lines'] as List? ?? const []).whereType<Map>().toList();
    final billDate = _parseDate(b['billDate']);
    final issued = _parseDate(r['issuedDate']);
    final lines = <Map<String, dynamic>>[];
    for (var i = 0; i < rawLines.length; i++) {
      lines.add({
        'id': _nextId(),
        'slNo': i + 1,
        'description': rawLines[i]['description']?.toString().trim() ?? '',
        'amount': _r(_num(rawLines[i]['amount'])),
        'expenseAccountId': null,
        'expenseAccountName': null,
      });
    }
    final total = _r(lines.fold<double>(0, (s, l) => s + (l['amount'] as double)));
    final today = DateTime(now.year, now.month, now.day);
    _validate({
      if (_str(b, 'billNumber') == null) 'billNumber': 'Enter the bill number.',
      if (billDate == null) 'billDate': 'Enter the bill date.',
      if (billDate != null && issued != null && billDate.isBefore(issued)) 'billDate': 'Bill date cannot be before the cash was issued.',
      if (billDate != null && billDate.isAfter(today)) 'billDate': 'Bill date cannot be in the future.',
      if (_str(b, 'usage') == null) 'usage': 'Enter what the money was used for.',
      if (b['certified'] != true) 'certified': 'Certify that the expense is genuine.',
      if (b['paperBillReceived'] != true) 'paperBillReceived': 'Confirm the paper bill was handed over.',
      if (lines.isEmpty) 'lines': 'Add at least one line.',
      if (lines.any((l) => (l['description'] as String).isEmpty)) 'lines': 'Every line needs a description.',
      if (lines.any((l) => (l['amount'] as double) <= 0)) 'lines': 'Every line needs an amount more than zero.',
    });
    final limit = _num(_policyOf(r['poolId'] as int)['perExpenseLimit']);
    if (total > limit) {
      throw MockApiError(422, 'PER_EXPENSE_LIMIT_EXCEEDED',
          'This bill is ${_money(total)}; the per-expense limit is ${_money(limit)}.', {'limit': limit, 'total': total});
    }
    return (lines: lines, total: total);
  }

  MockResponse _submitBill(_Ctx ctx, int requestId) {
    final r = _ownRequest(ctx, requestId);
    _status(r, ['Issued'], 'add bills');
    final fields = _billFields(ctx, r);
    final attachments = _attachments(ctx.body['attachments'] as List? ?? const [], required: true);
    final bill = <String, dynamic>{
      'id': _nextId(),
      'requestId': requestId,
      'billNumber': _str(ctx.body, 'billNumber'),
      'billDate': ctx.body['billDate'],
      'total': fields.total,
      'usage': _str(ctx.body, 'usage'),
      'place': _str(ctx.body, 'place'),
      'certified': true,
      'paperBillReceived': true,
      'status': 'Waiting',
      'verifiedBy': null,
      'verifiedByName': null,
      'verifiedAtUtc': null,
      'returnReason': null,
      'lines': fields.lines,
      'attachments': attachments,
      'createdAtUtc': _stamp,
      'updatedAtUtc': _stamp,
    };
    bills.add(bill);
    _audit(r['poolId'] as int, ctx, 'Bill submitted', 'Bill', bill['billNumber'] as String, '${_money(fields.total)} on ${r['number']}');
    return _created(Map<String, dynamic>.from(bill));
  }

  Map<String, dynamic> _bill(_Ctx ctx, int billId) {
    final bill = bills.where((b) => b['id'] == billId).firstOrNull;
    if (bill == null) throw MockApiError(404, 'BILL_NOT_FOUND', 'Bill $billId was not found.');
    _request(ctx, bill['requestId'] as int);
    return bill;
  }

  Map<String, dynamic> _ownEditableBill(_Ctx ctx, int billId) {
    final bill = _bill(ctx, billId);
    final r = _ownRequest(ctx, bill['requestId'] as int);
    _status(r, ['Issued'], 'change bills');
    if (bill['status'] != 'Waiting' && bill['status'] != 'Returned') {
      throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'Only waiting or returned bills can be changed.');
    }
    return bill;
  }

  MockResponse _updateBill(_Ctx ctx, int billId) {
    final bill = _ownEditableBill(ctx, billId);
    final r = _request(ctx, bill['requestId'] as int);
    final fields = _billFields(ctx, r);
    final added = _attachments(ctx.body['newAttachments'] as List? ?? const [], required: false);
    final keepIds = (ctx.body['keepAttachmentIds'] as List?)?.cast<int>();
    final kept = (bill['attachments'] as List)
        .cast<Map<String, dynamic>>()
        .where((a) => keepIds == null || keepIds.contains(a['id']))
        .toList();
    if (kept.isEmpty && added.isEmpty) {
      throw MockApiError(400, 'VALIDATION_ERROR', 'Attach at least one photo or PDF of the bill.');
    }
    bill
      ..['billNumber'] = _str(ctx.body, 'billNumber')
      ..['billDate'] = ctx.body['billDate']
      ..['usage'] = _str(ctx.body, 'usage')
      ..['place'] = _str(ctx.body, 'place')
      ..['lines'] = fields.lines
      ..['total'] = fields.total
      ..['attachments'] = [...kept, ...added]
      ..['status'] = 'Waiting'
      ..['returnReason'] = null
      ..['updatedAtUtc'] = _stamp;
    _audit(r['poolId'] as int, ctx, 'Bill changed', 'Bill', bill['billNumber'] as String, 'Sent again for checking');
    return _ok(Map<String, dynamic>.from(bill));
  }

  MockResponse _deleteBill(_Ctx ctx, int billId) {
    final bill = _ownEditableBill(ctx, billId);
    bills.remove(bill);
    final r = _request(ctx, bill['requestId'] as int);
    _audit(r['poolId'] as int, ctx, 'Bill deleted', 'Bill', bill['billNumber'] as String, '');
    return MockResponse.noContent();
  }

  MockResponse _verifyBill(_Ctx ctx, int billId) {
    _require(ctx, ImprestPermission.billApproval);
    final bill = _bill(ctx, billId);
    final r = _request(ctx, bill['requestId'] as int);
    _notSelf(ctx, r['requesterUserId'] as int, 'verify bills on');
    if (bill['status'] != 'Waiting') throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'This bill is already ${bill['status']}.');
    final b = ctx.body;
    final decision = _str(b, 'decision');
    if (decision == 'Return') {
      final reason = _str(b, 'returnReason') ?? '';
      _validate({if (reason.length < 3) 'returnReason': 'Enter why the bill is returned (at least 3 characters).'});
      bill
        ..['status'] = 'Returned'
        ..['returnReason'] = reason
        ..['verifiedBy'] = ctx.userId
        ..['verifiedByName'] = mockUserName(ctx.userId)
        ..['verifiedAtUtc'] = _stamp
        ..['updatedAtUtc'] = _stamp;
      _audit(r['poolId'] as int, ctx, 'Bill returned', 'Bill', bill['billNumber'] as String, reason);
      return _ok(Map<String, dynamic>.from(bill));
    }
    if (decision != 'Accept') _validate({'decision': 'Choose Accept or Return.'});
    final pool = _pool(ctx, r['poolId'] as int, read: false);
    final allowed = (pool['allowedExpenseAccountIds'] as List).cast<int>();
    final byLine = <int, int>{
      for (final m in (b['lineAccounts'] as List? ?? const []).whereType<Map>())
        if (m['billLineId'] is int && m['expenseAccountId'] is int) m['billLineId'] as int: m['expenseAccountId'] as int,
    };
    final fallback = b['defaultExpenseAccountId'] as int?;
    for (final line in (bill['lines'] as List).cast<Map<String, dynamic>>()) {
      final accountId = byLine[line['id']] ?? fallback;
      final account = mockFind(mockAccounts, accountId);
      if (accountId == null || !allowed.contains(accountId) || account?['isActive'] != true) {
        throw MockApiError(400, 'EXPENSE_ACCOUNT_NOT_ALLOWED',
            'Line ${line['slNo']} needs an active expense account allowed for this pool.', {'billLineId': line['id']});
      }
      line
        ..['expenseAccountId'] = accountId
        ..['expenseAccountName'] = account!['name'];
    }
    bill
      ..['status'] = 'Accepted'
      ..['verifiedBy'] = ctx.userId
      ..['verifiedByName'] = mockUserName(ctx.userId)
      ..['verifiedAtUtc'] = _stamp
      ..['updatedAtUtc'] = _stamp;
    _audit(r['poolId'] as int, ctx, 'Bill accepted', 'Bill', bill['billNumber'] as String, _money(_num(bill['total'])));
    return _ok(Map<String, dynamic>.from(bill));
  }

  Object _attachment(_Ctx ctx, int billId, int attachmentId) {
    final bill = _bill(ctx, billId);
    _readableRequest(ctx, bill['requestId'] as int);
    final meta = (bill['attachments'] as List).cast<Map<String, dynamic>>().where((a) => a['id'] == attachmentId).firstOrNull;
    final bytes = attachmentBytes[attachmentId];
    if (meta == null || bytes == null) throw MockApiError(404, 'ATTACHMENT_NOT_FOUND', 'Attachment was not found.');
    if (meta['mimeType'] == 'application/pdf' && (bytes.length < 5 || String.fromCharCodes(bytes.take(4)) != '%PDF')) {
      return MockPdfSpec('Bill attachment', meta['fileName'] as String, [MapEntry('Bill', bill['billNumber'] as String)]);
    }
    return MockResponse.bytes(bytes, meta['mimeType'] as String);
  }

  // ---------------------------------------------------------------------------
  // F. Refills
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _recoup(_Ctx ctx, int recoupId, {bool read = false}) {
    if (read) _require(ctx, ImprestPermission.recoupRead);
    final rc = recoups.where((r) => r['id'] == recoupId && r['branchId'] == ctx.branchId).firstOrNull;
    if (rc == null) throw MockApiError(404, 'RECOUP_NOT_FOUND', 'Refill $recoupId was not found.');
    return rc;
  }

  Map<String, dynamic> _recoupDto(Map<String, dynamic> rc) => Map<String, dynamic>.from(rc)..remove('requestIds');

  MockResponse _listRecoups(_Ctx ctx, int poolId) {
    _require(ctx, ImprestPermission.recoupRead);
    _pool(ctx, poolId, read: false);
    return _ok(recoups.where((r) => r['poolId'] == poolId).toList().reversed.map(_recoupDto).toList());
  }

  MockResponse _createRecoup(_Ctx ctx, int poolId) {
    _require(ctx, ImprestPermission.recoupCreate);
    final pool = _activePool(ctx, poolId);
    final signed = requests.where((r) => r['poolId'] == poolId && r['status'] == 'Signed').toList();
    if (signed.isEmpty) {
      throw MockApiError(422, 'VALIDATION_ERROR', 'No signed invoices are waiting for a refill.');
    }
    final b = ctx.body;
    final type = _str(b, 'type') ?? 'Regular';
    if (type == 'Emergency' && (_str(b, 'remarks')?.trim().length ?? 0) < 3) {
      throw MockApiError(400, 'VALIDATION_ERROR', 'Remarks are required for an emergency refill.',
          {'remarks': ['Enter at least 3 characters.']});
    }
    if (type == 'Regular' && _policyOf(poolId)['requireFullCycleClosure'] == true) {
      final open = requests.where((r) =>
          r['poolId'] == poolId &&
          (r['status'] == 'Issued' || _num(r['pendingDues']) > 0 || (r['status'] == 'Closed' && r['signedAtUtc'] == null)));
      if (open.isNotEmpty) {
        throw MockApiError(422, 'VALIDATION_ERROR',
            'The policy needs every request settled before a Regular refill; ${open.length} request(s) are still open. Use an Emergency refill.');
      }
    }
    final book = mockFind(mockBooks, b['bookId'] ?? pool['refillBookId'])!;
    _instrumentRules(book['bookType'] as String, b);
    final refillDate = _str(b, 'refillDate') ?? _today;
    final date = DateTime.parse(refillDate);
    final latestBill = bills
        .where((bl) => signed.any((r) => r['id'] == bl['requestId']) && bl['status'] == 'Accepted')
        .map((bl) => DateTime.parse(bl['billDate'] as String))
        .fold<DateTime?>(null, (m, d) => m == null || d.isAfter(m) ? d : m);
    if (latestBill != null && date.isBefore(latestBill)) {
      throw MockApiError(400, 'VALIDATION_ERROR',
          'Refill date cannot be before the latest bill date ${_date(latestBill)}.', {'latestBillDate': _date(latestBill)});
    }
    if (date.isAfter(DateTime(now.year, now.month, now.day))) {
      throw MockApiError(400, 'VALIDATION_ERROR', 'Refill date cannot be in the future.');
    }
    final expense = <int, double>{};
    final included = <Map<String, dynamic>>[];
    for (final r in signed) {
      final rid = r['id'] as int;
      for (final bl in bills.where((x) => x['requestId'] == rid && x['status'] == 'Accepted')) {
        for (final line in (bl['lines'] as List).cast<Map<String, dynamic>>()) {
          final acc = line['expenseAccountId'] as int;
          expense[acc] = (expense[acc] ?? 0) + _num(line['amount']);
        }
      }
      included.add({
        'requestId': rid,
        'requestNumber': r['number'],
        'closureNumber': r['closureNumber'],
        'requesterUserId': r['requesterUserId'],
        'requesterName': r['requesterName'],
        'departmentName': r['departmentName'],
        'cashTaken': r['amount'],
        'verifiedBillsTotal': _verifiedTotal(rid),
        'cashReturned': r['cashReturned'],
      });
    }
    final amount = _r(expense.values.fold<double>(0, (s, v) => s + v));
    final id = _nextId();
    final number = _number('REC');
    final accNo = _accountingNumber(book['bookType'] as String);
    final rc = <String, dynamic>{
      'id': id,
      'companyId': mockCompanyId,
      'branchId': ctx.branchId,
      'number': number,
      'poolId': poolId,
      'type': type,
      'bookId': book['id'],
      'bookName': book['name'],
      'bookType': book['bookType'],
      'instrumentId': b['instrumentId'],
      'instrumentNumber': _str(b, 'instrumentNumber'),
      'instrumentDate': b['instrumentDate'],
      'amount': amount,
      'refillDate': refillDate,
      'status': 'Posted',
      'includedRequestCount': included.length,
      'remarks': _str(b, 'remarks'),
      'journalId': ++_journalIds,
      'accountingVoucherNumber': accNo,
      'createdBy': ctx.userId,
      'createdByName': mockUserName(ctx.userId),
      'createdAtUtc': _stamp,
      'postedAtUtc': _stamp,
      'cancelledBy': null,
      'cancelledByName': null,
      'cancelledAtUtc': null,
      'cancelReason': null,
      'includedRequests': included,
      'expenseSummary': [
        for (final e in expense.entries)
          {'expenseAccountId': e.key, 'expenseAccountName': mockFind(mockAccounts, e.key)?['name'], 'amount': _r(e.value)}
      ],
    };
    recoups.add(rc);
    for (final r in signed) {
      r
        ..['status'] = 'Refilled'
        ..['recoupId'] = id
        ..['updatedAtUtc'] = _stamp;
    }
    _event(poolId, 'Refill', number, accNo, '$type refill from ${book['name']} (${included.length} invoices)',
        cashIn: amount, date: refillDate);
    _audit(poolId, ctx, 'Refill posted', 'Recoup', number, '${_money(amount)} journal $accNo');
    return _created(_recoupDto(rc));
  }

  MockResponse _cancelRecoup(_Ctx ctx, int recoupId) {
    _require(ctx, ImprestPermission.recoupDelete);
    final rc = _recoup(ctx, recoupId);
    if (rc['status'] != 'Posted') throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'This refill is already cancelled.');
    final reason = _str(ctx.body, 'reason') ?? '';
    _validate({if (reason.length < 3) 'reason': 'Enter the cancel reason (at least 3 characters).'});
    final pool = _pool(ctx, rc['poolId'] as int, read: false);
    final amount = _num(rc['amount']);
    if (amount > _num(balanceOf(pool)['cashInBox']) + 0.001) {
      throw MockApiError(422, 'INSUFFICIENT_CASH_IN_BOX', 'The refilled cash has already been spent; the refill cannot be cancelled.');
    }
    rc
      ..['status'] = 'Cancelled'
      ..['cancelledBy'] = ctx.userId
      ..['cancelledByName'] = mockUserName(ctx.userId)
      ..['cancelledAtUtc'] = _stamp
      ..['cancelReason'] = reason;
    for (final r in requests.where((r) => r['recoupId'] == recoupId)) {
      r
        ..['status'] = 'Signed'
        ..['recoupId'] = null
        ..['updatedAtUtc'] = _stamp;
    }
    _event(rc['poolId'] as int, 'RefillCancelled', rc['number'] as String, rc['accountingVoucherNumber'] as String?,
        'Refill cancelled: $reason', cashOut: amount);
    _audit(rc['poolId'] as int, ctx, 'Refill cancelled', 'Recoup', rc['number'] as String, reason);
    return _ok(_recoupDto(rc));
  }

  // ---------------------------------------------------------------------------
  // G. Reports
  // ---------------------------------------------------------------------------

  MockResponse _statement(_Ctx ctx, int poolId) {
    _require(ctx, ImprestPermission.reportRead);
    final pool = _pool(ctx, poolId, read: false);
    final from = _parseDate(ctx.query['fromDate']) ?? DateTime(now.year, now.month, 1);
    final to = _parseDate(ctx.query['toDate']) ?? DateTime(now.year, now.month, now.day);
    if (to.isBefore(from)) throw MockApiError(400, 'VALIDATION_ERROR', 'To date cannot be before from date.');
    final all = events.where((e) => e['poolId'] == poolId).toList()
      ..sort((a, b) {
        final c = (a['date'] as String).compareTo(b['date'] as String);
        return c != 0 ? c : (a['seq'] as int).compareTo(b['seq'] as int);
      });
    double opening = 0;
    double running = 0;
    final entries = <Map<String, dynamic>>[];
    double funding = 0, decreases = 0, issued = 0, returned = 0, refills = 0;
    for (final e in all) {
      final d = DateTime.parse(e['date'] as String);
      final net = _num(e['cashIn']) - _num(e['cashOut']);
      if (d.isBefore(from)) {
        opening += net;
        running = opening;
        continue;
      }
      if (d.isAfter(to)) continue;
      running += net;
      switch (e['eventType']) {
        case 'Funding' || 'Increase':
          funding += _num(e['cashIn']);
        case 'Decrease' || 'Close':
          decreases += _num(e['cashOut']);
        case 'CashIssued':
          issued += _num(e['cashOut']);
        case 'CashReturned' || 'DuesSettled':
          returned += _num(e['cashIn']);
        case 'Refill':
          refills += _num(e['cashIn']);
        case 'RefillCancelled':
          refills -= _num(e['cashOut']);
      }
      entries.add({...e, 'runningBoxBalance': _r(running)}
        ..remove('seq')
        ..remove('poolId'));
    }
    final balance = balanceOf(pool);
    final gl = _r(_num(balance['fixedAmount']) + glDifference);
    return _ok({
      'poolId': poolId,
      'poolName': pool['name'],
      'poolStatus': pool['status'],
      'currencyCode': pool['currencyCode'],
      'decimalPrecision': pool['decimalPrecision'],
      'periodFrom': _date(from),
      'periodTo': _date(to),
      'generatedAtUtc': _stamp,
      'openingCashInBox': _r(opening),
      'fundingAndIncreases': _r(funding),
      'decreasesAndClosures': _r(decreases),
      'cashIssued': _r(issued),
      'cashReturned': _r(returned),
      'refillsPosted': _r(refills),
      'closingCashInBox': _r(running),
      'fixedAmount': balance['fixedAmount'],
      'currentCashInBox': balance['cashInBox'],
      'cashWithPeople': balance['cashWithPeople'],
      'pendingDues': balance['pendingDues'],
      'billsNotYetRefilled': balance['billsNotYetRefilled'],
      'imprestAdvanceGlBalance': gl,
      'invariantBalanced': glDifference == 0,
      'yearEndWarning': balance['yearEndWarning'],
      'entries': entries,
    });
  }

  MockResponse _register(_Ctx ctx, int poolId) {
    _require(ctx, ImprestPermission.reportRead);
    final pool = _pool(ctx, poolId, read: false);
    final from = _parseDate(ctx.query['fromDate']);
    final to = _parseDate(ctx.query['toDate']);
    final status = ctx.query['status'];
    final requester = int.tryParse(ctx.query['requesterUserId'] ?? '');
    final rows = <Map<String, dynamic>>[];
    for (final r in requests.where((r) => r['poolId'] == poolId)) {
      final d = DateTime.parse(r['requestDate'] as String);
      if (from != null && d.isBefore(from)) continue;
      if (to != null && d.isAfter(to)) continue;
      if (status != null && r['status'] != status) continue;
      if (requester != null && r['requesterUserId'] != requester) continue;
      final rc = r['recoupId'] == null ? null : recoups.where((x) => x['id'] == r['recoupId']).firstOrNull;
      rows.add({
        'requestId': r['id'],
        'number': r['number'],
        'requestDate': r['requestDate'],
        'requesterUserId': r['requesterUserId'],
        'requesterName': r['requesterName'],
        'departmentName': r['departmentName'],
        'place': r['place'],
        'purpose': r['purpose'],
        'status': r['status'],
        'amountRequested': r['amount'],
        'amountIssued': r['issuedDate'] == null ? 0.0 : r['amount'],
        'voucherNumber': r['voucherNumber'],
        'issuedDate': r['issuedDate'],
        'verifiedBillsTotal': _verifiedTotal(r['id'] as int),
        'waitingBillsCount': bills.where((b) => b['requestId'] == r['id'] && b['status'] == 'Waiting').length,
        'cashReturned': r['cashReturned'],
        'pendingDues': r['pendingDues'],
        'closureNumber': r['closureNumber'],
        'closedAtUtc': r['closedAtUtc'],
        'signedBy': r['signedBy'],
        'signedByName': r['signedByName'],
        'signedAtUtc': r['signedAtUtc'],
        'recoupId': r['recoupId'],
        'recoupNumber': rc?['number'],
        'accountingVoucherNumber': rc?['accountingVoucherNumber'],
      });
    }
    double sum(String k) => _r(rows.fold<double>(0, (s, r) => s + _num(r[k])));
    final refilled = _r(rows.where((r) => r['status'] == 'Refilled').fold<double>(0, (s, r) => s + _num(r['verifiedBillsTotal'])));
    return _ok({
      'poolId': poolId,
      'poolName': pool['name'],
      'poolStatus': pool['status'],
      'currencyCode': pool['currencyCode'],
      'decimalPrecision': pool['decimalPrecision'],
      'generatedAtUtc': _stamp,
      'totalRequests': rows.length,
      'totalCashIssued': sum('amountIssued'),
      'totalVerifiedBills': sum('verifiedBillsTotal'),
      'totalCashReturned': sum('cashReturned'),
      'totalPendingDues': sum('pendingDues'),
      'totalRefilledBills': refilled,
      'totalUnrefilledBills': _r(sum('verifiedBillsTotal') - refilled),
      'rows': rows.reversed.toList(),
    });
  }

  /// Proposed (O8): paged audit trail, newest first.
  /// `GET /pools/{poolId}/audit` in the `PagedAuditLogDto` shape.
  MockResponse _auditReport(_Ctx ctx, int poolId) {
    _require(ctx, ImprestPermission.reportRead);
    final pool = _pool(ctx, poolId, read: false);
    final page = int.tryParse(ctx.query['page'] ?? '') ?? 1;
    final limit = int.tryParse(ctx.query['limit'] ?? '') ?? 50;
    if (page < 1 || limit < 1 || limit > 200) {
      throw MockApiError(400, 'VALIDATION_ERROR', 'page must be 1 or more and limit 1 to 200.');
    }
    final entityType = ctx.query['entityType']?.toLowerCase();
    final actor = int.tryParse(ctx.query['actorUserId'] ?? '');
    final from = DateTime.tryParse(ctx.query['fromDate'] ?? '');
    final to = DateTime.tryParse(ctx.query['toDate'] ?? '');
    String wireType(String t) => t.startsWith('Imprest') ? t : 'Imprest$t';
    final list = audit.where((a) {
      if (a['poolId'] != poolId) return false;
      if (entityType != null && wireType(a['entityType'] as String).toLowerCase() != entityType) return false;
      if (actor != null && a['userId'] != actor) return false;
      final day = DateTime.parse(a['atUtc'] as String).toLocal();
      final date = DateTime(day.year, day.month, day.day);
      if (from != null && date.isBefore(from)) return false;
      if (to != null && date.isAfter(to)) return false;
      return true;
    }).toList().reversed.toList();
    final items = list.skip((page - 1) * limit).take(limit).map((a) => {
          'id': a['id'],
          'poolId': a['poolId'],
          'entityType': wireType(a['entityType'] as String),
          'entityId': a['reference'],
          'action': a['action'],
          'actorUserId': a['userId'],
          'actorName': a['userName'],
          'occurredAtUtc': a['atUtc'],
          'oldValues': null,
          'newValues': {'details': a['details']},
        });
    return _ok({
      'poolId': poolId,
      'poolName': pool['name'],
      'page': page,
      'limit': limit,
      'totalCount': list.length,
      'totalPages': list.isEmpty ? 1 : (list.length / limit).ceil(),
      'items': items.toList(),
    });
  }


  /// Issued requests still open more than [days] days after the cash went out.
  List<Map<String, dynamic>> _overdue(int poolId, int days) {
    final today = DateTime(now.year, now.month, now.day);
    return requests.where((r) {
      if (r['poolId'] != poolId || r['status'] != 'Issued') return false;
      final issued = DateTime.tryParse('${r['issuedDate']}');
      return issued != null && today.difference(issued).inDays > days;
    }).toList();
  }

  /// `GET /attention` in the `AttentionSummaryDto` shape: alerts this user
  /// can act on, filtered by permission, custodian and R1 (API doc 4G).
  MockResponse _attention(_Ctx ctx) {
    if (MockPersonas.byId(ctx.userId).permissions.isEmpty) {
      throw MockApiError(403, 'FORBIDDEN', 'You do not have any Imprest permission.');
    }
    final items = <Map<String, dynamic>>[];
    final pool = _branchPool(ctx.branchId);
    void add(String type, String severity, String title, String message, List<int> ids, {double? amount}) {
      if (ids.isEmpty) return;
      items.add({
        'type': type,
        'severity': severity,
        'title': title,
        'message': message,
        'count': ids.length,
        'amount': amount,
        'relatedIds': ids,
      });
    }

    bool has(ImprestPermission p) => _has(ctx, p);
    if (pool == null || pool['status'] == 'Closed') {
      return _ok({'poolId': null, 'poolName': null, 'poolStatus': null, 'currencyCode': 'INR', 'decimalPrecision': 2,
          'generatedAtUtc': _stamp, 'totalAlerts': 0, 'items': <Object>[]});
    }
    final poolId = pool['id'] as int;
    final isCustodian = pool['custodianUserId'] == ctx.userId;
    final reqs = requests.where((r) => r['poolId'] == poolId).toList();
    final balance = balanceOf(pool);
    final policy = _policyOf(poolId);
    List<int> ids(Iterable<Map<String, dynamic>> rows) => rows.map((r) => r['id'] as int).toList();
    double sum(Iterable<Map<String, dynamic>> rows, String field) => rows.fold<double>(0, (s, r) => s + _num(r[field]));

    if (pool['status'] == 'AwaitingCustodianSignature' && (isCustodian || has(ImprestPermission.poolRead))) {
      add('FundingSignaturePending', 'Warning', 'Funding awaits custodian signature',
          'The custodian has not yet signed for the pool cash.', [poolId], amount: _num(pool['fixedAmount']));
    }
    final pct = (policy['lowBalanceAlertPercent'] as num?)?.toDouble() ?? 20;
    if (pool['status'] == 'Active' &&
        (has(ImprestPermission.recoupCreate) || has(ImprestPermission.poolRead) || has(ImprestPermission.cashCreate) || isCustodian) &&
        _num(balance['cashInBox']) < _num(balance['fixedAmount']) * pct / 100) {
      add('LowCashInBox', 'Warning', 'Low cash in box', 'Cash in box is below ${pct.toStringAsFixed(0)}% of the fixed amount.',
          [poolId], amount: _num(balance['cashInBox']));
    }
    if (has(ImprestPermission.poolApproval)) {
      final pending = changes.where((c) => c['poolId'] == poolId && c['status'] == 'Pending' && c['requestedBy'] != ctx.userId);
      add('PendingPoolChange', 'Info', 'Pool change awaiting approval', '${pending.length} pool change(s) wait for a decision.',
          ids(pending));
    }
    if (has(ImprestPermission.cashCreate)) {
      final toIssue = reqs.where((r) => r['status'] == 'Pending' && r['requesterUserId'] != ctx.userId);
      add('PendingCashRequests', 'Info', 'Cash requests to issue', '${toIssue.length} request(s) wait for cash.', ids(toIssue),
          amount: sum(toIssue, 'amount'));
    }
    if (has(ImprestPermission.billApproval)) {
      final waiting = bills.where((b) =>
          b['status'] == 'Waiting' && reqs.any((r) => r['id'] == b['requestId'] && r['requesterUserId'] != ctx.userId));
      add('WaitingBillsToVerify', 'Warning', 'Bills awaiting verification',
          '${waiting.length} submitted bill(s) are waiting for verification.', ids(waiting), amount: sum(waiting, 'total'));
    }
    if (has(ImprestPermission.requestCreate)) {
      final returned = bills.where((b) =>
          b['status'] == 'Returned' && reqs.any((r) => r['id'] == b['requestId'] && r['requesterUserId'] == ctx.userId));
      add('ReturnedBillsToFix', 'Warning', 'Bills returned to you', '${returned.length} of your bill(s) need correction.',
          ids(returned), amount: sum(returned, 'total'));
    }
    if (has(ImprestPermission.coveringApproval)) {
      final closed = reqs.where((r) => r['status'] == 'Closed' && _num(r['pendingDues']) == 0 && r['requesterUserId'] != ctx.userId);
      add('ClosedAwaitingCoveringNote', 'Info', 'Covering notes to sign', '${closed.length} closed request(s) need a covering note.',
          ids(closed));
    }
    if (has(ImprestPermission.recoupCreate)) {
      final signed = reqs.where((r) => r['status'] == 'Signed');
      add('SignedReadyForRefill', 'Info', 'Invoices ready for refill', '${signed.length} signed invoice(s) can be refilled.',
          ids(signed), amount: signed.fold<double>(0, (s, r) => s + _verifiedTotal(r['id'] as int)));
    }
    final allBranch = has(ImprestPermission.cashCreate) || has(ImprestPermission.requestRead) || has(ImprestPermission.reportRead);
    final scope = allBranch ? reqs : (has(ImprestPermission.requestCreate) ? reqs.where((r) => r['requesterUserId'] == ctx.userId) : <Map<String, dynamic>>[]);
    final dues = scope.where((r) => _num(r['pendingDues']) > 0);
    add('PendingDuesRequests', 'Warning', 'Pending dues', '${dues.length} request(s) have unpaid dues.', ids(dues),
        amount: sum(dues, 'pendingDues'));
    final days = (policy['settlementDueDays'] as num?)?.toInt() ?? 7;
    final overdueIds = _overdue(poolId, days).map((r) => r['id'] as int).toSet();
    final overdue = scope.where((r) => overdueIds.contains(r['id']));
    add('OverdueAdvances', 'Critical', 'Overdue cash advances',
        '${overdue.length} issued advance(s) have exceeded the $days-day settlement window.', ids(overdue),
        amount: sum(overdue, 'amount'));
    final yearEnd = balance['yearEndWarning'];
    if (yearEnd != null &&
        (has(ImprestPermission.recoupCreate) || has(ImprestPermission.reportRead) || has(ImprestPermission.poolRead))) {
      add('YearEndWarning', 'Warning', 'Year-end warning', yearEnd.toString(), [poolId]);
    }
    return _ok({
      'poolId': poolId,
      'poolName': pool['name'],
      'poolStatus': pool['status'],
      'currencyCode': 'INR',
      'decimalPrecision': 2,
      'generatedAtUtc': _stamp,
      'totalAlerts': items.length,
      'items': items,
    });
  }

  // ---------------------------------------------------------------------------
  // Voucher PDFs
  // ---------------------------------------------------------------------------

  MockPdfSpec _voucher(_Ctx ctx, String type, int id) {
    String m(dynamic v) => _money(_num(v));
    switch (type) {
      case 'funding':
        final pool = _pool(ctx, id, read: false);
        if (!_has(ctx, ImprestPermission.poolRead) && pool['custodianUserId'] != ctx.userId) {
          _require(ctx, ImprestPermission.poolRead);
        }
        if (pool['fundingVoucherNumber'] == null) throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'The pool is not funded yet.');
        return MockPdfSpec('Imprest Funding Voucher', pool['fundingVoucherNumber'] as String, [
          MapEntry('Pool', pool['name'] as String),
          MapEntry('Amount', m(pool['fixedAmount'])),
          MapEntry('Funding date', '${pool['fundingDate']}'),
          MapEntry('Book', '${pool['fundingBookName']} (${pool['fundingBookType']})'),
          MapEntry('Instrument', pool['fundingInstrumentNumber']?.toString() ?? '-'),
          MapEntry('Accounting voucher', '${pool['fundingAccountingVoucherNumber']}'),
          MapEntry('Custodian', pool['custodianName'] as String),
          MapEntry('Custodian signed', pool['custodianSignedAtUtc']?.toString() ?? 'Not yet'),
        ]);
      case 'change':
        final c = changes.where((c) => c['id'] == id).firstOrNull;
        if (c == null) throw MockApiError(404, 'POOL_CHANGE_NOT_FOUND', 'Change $id was not found.');
        if (!_has(ctx, ImprestPermission.poolRead)) _require(ctx, ImprestPermission.poolApproval);
        return MockPdfSpec('Imprest Pool Change Voucher', c['voucherNumber']?.toString() ?? 'Pending', [
          MapEntry('Change', c['changeType'] as String),
          MapEntry('From', m(c['oldAmount'])),
          MapEntry('To', m(c['newAmount'])),
          MapEntry('Difference', m(c['differenceAmount'])),
          MapEntry('Reason', c['reason'] as String),
          MapEntry('Status', c['status'] as String),
          MapEntry('Requested by', c['requestedByName'] as String),
          MapEntry('Approved by', c['approvedByName']?.toString() ?? '-'),
        ]);
      case 'cash-issue':
        final r = _readableRequest(ctx, id);
        if (r['voucherNumber'] == null) throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'Cash is not issued yet.');
        return MockPdfSpec('Imprest Cash Issue Voucher', r['voucherNumber'] as String, [
          MapEntry('Request', r['number'] as String),
          MapEntry('Paid to', r['requesterName'] as String),
          MapEntry('Department', r['departmentName'] as String),
          MapEntry('Purpose', r['purpose'] as String),
          MapEntry('Amount', m(r['amount'])),
          MapEntry('Issued by', r['issuedByName']?.toString() ?? '-'),
          MapEntry('Issued on', r['issuedDate']?.toString() ?? '-'),
          const MapEntry('Received by (signature)', '______________________'),
        ]);
      case 'invoice':
        final r = _readableRequest(ctx, id);
        if (r['closureNumber'] == null) throw MockApiError(409, 'INVALID_STATE_TRANSITION', 'The request is not closed yet.');
        final lines = <List<String>>[];
        for (final b in bills.where((b) => b['requestId'] == id && b['status'] == 'Accepted')) {
          for (final l in (b['lines'] as List).cast<Map<String, dynamic>>()) {
            lines.add(['${b['billNumber']}', '${b['billDate']}', '${l['description']}', '${l['expenseAccountName']}', m(l['amount'])]);
          }
        }
        return MockPdfSpec('Imprest Invoice and Covering Note', r['closureNumber'] as String, [
          MapEntry('Request', r['number'] as String),
          MapEntry('Requester', r['requesterName'] as String),
          MapEntry('Cash taken', m(r['amount'])),
          MapEntry('Verified bills', m(_verifiedTotal(id))),
          MapEntry('Cash returned', m(r['cashReturned'])),
          MapEntry('Pending dues', m(r['pendingDues'])),
          MapEntry('Covering note signed by', r['signedByName']?.toString() ?? 'Not signed'),
        ], tableHeader: const ['Bill', 'Date', 'Description', 'Expense account', 'Amount'], table: lines);
      case 'recoup':
        final rc = _recoup(ctx, id);
        if (!_has(ctx, ImprestPermission.recoupRead)) _require(ctx, ImprestPermission.reportRead);
        return MockPdfSpec('Imprest Refill Voucher', rc['number'] as String, [
          MapEntry('Type', rc['type'] as String),
          MapEntry('Status', rc['status'] as String),
          MapEntry('Refill date', rc['refillDate'] as String),
          MapEntry('Book', '${rc['bookName']} (${rc['bookType']})'),
          MapEntry('Instrument', rc['instrumentNumber']?.toString() ?? '-'),
          MapEntry('Amount', m(rc['amount'])),
          MapEntry('Accounting voucher', rc['accountingVoucherNumber']?.toString() ?? '-'),
        ], tableHeader: const ['Expense account', 'Amount'], table: [
          for (final e in (rc['expenseSummary'] as List).cast<Map<String, dynamic>>()) ['${e['expenseAccountName']}', m(e['amount'])]
        ]);
    }
    throw MockApiError(404, 'NOT_FOUND', 'Unknown voucher type $type.');
  }
}
