import 'package:equatable/equatable.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/json_read.dart';

class StatementEntry extends Equatable {
  const StatementEntry({
    required this.eventType,
    required this.referenceNumber,
    required this.description,
    required this.cashIn,
    required this.cashOut,
    required this.runningBoxBalance,
    this.date,
    this.accountingVoucherNumber,
  });

  factory StatementEntry.fromJson(Map<String, dynamic> j) => StatementEntry(
        date: readDate(j['date']),
        eventType: readString(j['eventType']),
        referenceNumber: readString(j['referenceNumber']),
        accountingVoucherNumber: readStringOrNull(j['accountingVoucherNumber']),
        description: readString(j['description']),
        cashIn: readDouble(j['cashIn']),
        cashOut: readDouble(j['cashOut']),
        runningBoxBalance: readDouble(j['runningBoxBalance']),
      );

  final DateTime? date;
  final String eventType;
  final String referenceNumber;
  final String? accountingVoucherNumber;
  final String description;
  final double cashIn;
  final double cashOut;
  final double runningBoxBalance;

  @override
  List<Object?> get props => [date, referenceNumber, eventType, cashIn, cashOut];
}

/// `PoolStatementDto`.
class PoolStatement extends Equatable {
  const PoolStatement({
    required this.poolId,
    required this.poolName,
    required this.poolStatus,
    required this.currencyCode,
    required this.decimalPrecision,
    required this.openingCashInBox,
    required this.fundingAndIncreases,
    required this.decreasesAndClosures,
    required this.cashIssued,
    required this.cashReturned,
    required this.refillsPosted,
    required this.closingCashInBox,
    required this.fixedAmount,
    required this.currentCashInBox,
    required this.cashWithPeople,
    required this.pendingDues,
    required this.billsNotYetRefilled,
    required this.imprestAdvanceGlBalance,
    required this.invariantBalanced,
    required this.entries,
    this.periodFrom,
    this.periodTo,
    this.generatedAt,
    this.yearEndWarning,
  });

  factory PoolStatement.fromJson(Map<String, dynamic> j) => PoolStatement(
        poolId: readInt(j['poolId']),
        poolName: readString(j['poolName']),
        poolStatus: readEnum(j['poolStatus'], PoolStatus.values, PoolStatus.unknown, (e) => e.wire),
        currencyCode: readString(j['currencyCode']),
        decimalPrecision: readInt(j['decimalPrecision'], 2),
        periodFrom: readDate(j['periodFrom']),
        periodTo: readDate(j['periodTo']),
        generatedAt: readTimestamp(j['generatedAtUtc']),
        openingCashInBox: readDouble(j['openingCashInBox']),
        fundingAndIncreases: readDouble(j['fundingAndIncreases']),
        decreasesAndClosures: readDouble(j['decreasesAndClosures']),
        cashIssued: readDouble(j['cashIssued']),
        cashReturned: readDouble(j['cashReturned']),
        refillsPosted: readDouble(j['refillsPosted']),
        closingCashInBox: readDouble(j['closingCashInBox']),
        fixedAmount: readDouble(j['fixedAmount']),
        currentCashInBox: readDouble(j['currentCashInBox']),
        cashWithPeople: readDouble(j['cashWithPeople']),
        pendingDues: readDouble(j['pendingDues']),
        billsNotYetRefilled: readDouble(j['billsNotYetRefilled']),
        imprestAdvanceGlBalance: readDouble(j['imprestAdvanceGlBalance']),
        invariantBalanced: readBool(j['invariantBalanced'], true),
        yearEndWarning: readStringOrNull(j['yearEndWarning']),
        entries: readList(j['entries']).map(StatementEntry.fromJson).toList(),
      );

  final int poolId;
  final String poolName;
  final PoolStatus poolStatus;
  final String currencyCode;
  final int decimalPrecision;
  final DateTime? periodFrom;
  final DateTime? periodTo;
  final DateTime? generatedAt;
  final double openingCashInBox;
  final double fundingAndIncreases;
  final double decreasesAndClosures;
  final double cashIssued;
  final double cashReturned;
  final double refillsPosted;
  final double closingCashInBox;
  final double fixedAmount;
  final double currentCashInBox;
  final double cashWithPeople;
  final double pendingDues;
  final double billsNotYetRefilled;
  final double imprestAdvanceGlBalance;
  final bool invariantBalanced;
  final String? yearEndWarning;
  final List<StatementEntry> entries;

  @override
  List<Object?> get props => [poolId, periodFrom, periodTo, generatedAt, entries];
}

class RegisterRow extends Equatable {
  const RegisterRow({
    required this.requestId,
    required this.number,
    required this.requesterName,
    required this.departmentName,
    required this.purpose,
    required this.status,
    required this.amountRequested,
    required this.amountIssued,
    required this.verifiedBillsTotal,
    required this.waitingBillsCount,
    required this.cashReturned,
    required this.pendingDues,
    this.requestDate,
    this.requesterUserId,
    this.place,
    this.voucherNumber,
    this.issuedDate,
    this.closureNumber,
    this.closedAt,
    this.signedByName,
    this.signedAt,
    this.recoupId,
    this.recoupNumber,
    this.accountingVoucherNumber,
  });

  factory RegisterRow.fromJson(Map<String, dynamic> j) => RegisterRow(
        requestId: readInt(j['requestId']),
        number: readString(j['number']),
        requestDate: readDate(j['requestDate']),
        requesterUserId: readIntOrNull(j['requesterUserId']),
        requesterName: readString(j['requesterName']),
        departmentName: readString(j['departmentName']),
        place: readStringOrNull(j['place']),
        purpose: readString(j['purpose']),
        status: readEnum(j['status'], RequestStatus.values, RequestStatus.unknown, (e) => e.wire),
        amountRequested: readDouble(j['amountRequested']),
        amountIssued: readDouble(j['amountIssued']),
        voucherNumber: readStringOrNull(j['voucherNumber']),
        issuedDate: readDate(j['issuedDate']),
        verifiedBillsTotal: readDouble(j['verifiedBillsTotal']),
        waitingBillsCount: readInt(j['waitingBillsCount']),
        cashReturned: readDouble(j['cashReturned']),
        pendingDues: readDouble(j['pendingDues']),
        closureNumber: readStringOrNull(j['closureNumber']),
        closedAt: readTimestamp(j['closedAtUtc']),
        signedByName: readStringOrNull(j['signedByName']),
        signedAt: readTimestamp(j['signedAtUtc']),
        recoupId: readIntOrNull(j['recoupId']),
        recoupNumber: readStringOrNull(j['recoupNumber']),
        accountingVoucherNumber: readStringOrNull(j['accountingVoucherNumber']),
      );

  final int requestId;
  final String number;
  final DateTime? requestDate;
  final int? requesterUserId;
  final String requesterName;
  final String departmentName;
  final String? place;
  final String purpose;
  final RequestStatus status;
  final double amountRequested;
  final double amountIssued;
  final String? voucherNumber;
  final DateTime? issuedDate;
  final double verifiedBillsTotal;
  final int waitingBillsCount;
  final double cashReturned;
  final double pendingDues;
  final String? closureNumber;
  final DateTime? closedAt;
  final String? signedByName;
  final DateTime? signedAt;
  final int? recoupId;
  final String? recoupNumber;
  final String? accountingVoucherNumber;

  @override
  List<Object?> get props => [requestId, status, verifiedBillsTotal, pendingDues];
}

/// `PoolRegisterDto`.
class PoolRegister extends Equatable {
  const PoolRegister({
    required this.poolId,
    required this.poolName,
    required this.decimalPrecision,
    required this.totalRequests,
    required this.totalCashIssued,
    required this.totalVerifiedBills,
    required this.totalCashReturned,
    required this.totalPendingDues,
    required this.totalRefilledBills,
    required this.totalUnrefilledBills,
    required this.rows,
    this.generatedAt,
  });

  factory PoolRegister.fromJson(Map<String, dynamic> j) => PoolRegister(
        poolId: readInt(j['poolId']),
        poolName: readString(j['poolName']),
        decimalPrecision: readInt(j['decimalPrecision'], 2),
        generatedAt: readTimestamp(j['generatedAtUtc']),
        totalRequests: readInt(j['totalRequests']),
        totalCashIssued: readDouble(j['totalCashIssued']),
        totalVerifiedBills: readDouble(j['totalVerifiedBills']),
        totalCashReturned: readDouble(j['totalCashReturned']),
        totalPendingDues: readDouble(j['totalPendingDues']),
        totalRefilledBills: readDouble(j['totalRefilledBills']),
        totalUnrefilledBills: readDouble(j['totalUnrefilledBills']),
        rows: readList(j['rows']).map(RegisterRow.fromJson).toList(),
      );

  final int poolId;
  final String poolName;
  final int decimalPrecision;
  final DateTime? generatedAt;
  final int totalRequests;
  final double totalCashIssued;
  final double totalVerifiedBills;
  final double totalCashReturned;
  final double totalPendingDues;
  final double totalRefilledBills;
  final double totalUnrefilledBills;
  final List<RegisterRow> rows;

  @override
  List<Object?> get props => [poolId, generatedAt, rows];
}

/// Proposed (DESIGN.md O8): `GET /pools/{id}/controls`.
class ControlCheck extends Equatable {
  const ControlCheck({required this.code, required this.title, required this.level, required this.detail, this.count, this.amount});

  factory ControlCheck.fromJson(Map<String, dynamic> j) => ControlCheck(
        code: readString(j['code']),
        title: readString(j['title']),
        level: readEnum(j['status'], AlertLevel.values, AlertLevel.info, (e) => e.wire),
        detail: readString(j['detail']),
        count: readIntOrNull(j['count']),
        amount: readDoubleOrNull(j['amount']),
      );

  final String code;
  final String title;
  final AlertLevel level;
  final String detail;
  final int? count;
  final double? amount;

  @override
  List<Object?> get props => [code, level, detail];
}

/// Proposed (DESIGN.md O8): `GET /pools/{id}/audit` row.
/// `entityType` values the audit endpoint filters on (API doc 4G).
enum AuditEntityType {
  pool('ImprestPool', 'Pool'),
  policy('ImprestPolicy', 'Policy'),
  personLimit('ImprestPersonLimit', 'Person limit'),
  poolChange('ImprestPoolChange', 'Pool change'),
  request('ImprestRequest', 'Request'),
  bill('ImprestBill', 'Bill'),
  recoup('ImprestRecoup', 'Refill');

  const AuditEntityType(this.wire, this.label);
  final String wire;
  final String label;

  static String labelOf(String wire) =>
      values.where((e) => e.wire.toLowerCase() == wire.toLowerCase()).firstOrNull?.label ?? wire;
}

/// One row of `PagedAuditLogDto.items`.
class AuditEntry extends Equatable {
  const AuditEntry({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.action,
    required this.actorUserId,
    required this.actorName,
    this.at,
    this.oldValues = const {},
    this.newValues = const {},
  });

  factory AuditEntry.fromJson(Map<String, dynamic> j) => AuditEntry(
        id: readInt(j['id']),
        entityType: readString(j['entityType']),
        entityId: readString(j['entityId']),
        action: readString(j['action']),
        actorUserId: readInt(j['actorUserId']),
        actorName: readString(j['actorName']),
        at: readTimestamp(j['occurredAtUtc']),
        oldValues: j['oldValues'] is Map ? readMap(j['oldValues']) : const {},
        newValues: j['newValues'] is Map ? readMap(j['newValues']) : const {},
      );

  final int id;
  final String entityType;
  final String entityId;
  final String action;

  /// 0 for automated "System" entries (the overdue check job).
  final int actorUserId;
  final String actorName;
  final DateTime? at;
  final Map<String, dynamic> oldValues;
  final Map<String, dynamic> newValues;

  /// "field: old -> new" for every field that was set or changed.
  String get changes {
    final keys = {...oldValues.keys, ...newValues.keys};
    return keys.map((k) {
      final before = oldValues[k];
      final after = newValues[k];
      if (!oldValues.containsKey(k)) return '$k: $after';
      if (!newValues.containsKey(k)) return '$k: $before (removed)';
      return before == after ? null : '$k: $before -> $after';
    }).whereType<String>().join('; ');
  }

  @override
  List<Object?> get props => [id];
}

/// `PagedAuditLogDto`.
class AuditPage extends Equatable {
  const AuditPage({required this.page, required this.limit, required this.totalCount, required this.totalPages, required this.items});

  factory AuditPage.fromJson(Map<String, dynamic> j) => AuditPage(
        page: readInt(j['page'], 1),
        limit: readInt(j['limit'], 50),
        totalCount: readInt(j['totalCount']),
        totalPages: readInt(j['totalPages'], 1),
        items: readList(j['items']).map(AuditEntry.fromJson).toList(),
      );

  final int page;
  final int limit;
  final int totalCount;
  final int totalPages;
  final List<AuditEntry> items;

  @override
  List<Object?> get props => [page, limit, totalCount, items];
}
