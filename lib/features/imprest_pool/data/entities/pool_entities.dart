import 'package:equatable/equatable.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/json_read.dart';

/// `PoolDetailDto.balance`. Invariant: cashInBox + cashWithPeople +
/// pendingDues + billsNotYetRefilled == fixedAmount.
class PoolBalance extends Equatable {
  const PoolBalance({
    required this.fixedAmount,
    required this.cashInBox,
    required this.cashWithPeople,
    required this.pendingDues,
    required this.billsNotYetRefilled,
    required this.openRequestCount,
    required this.waitingBillCount,
    required this.pendingDuesRequestCount,
    required this.unsignedClosedRequestCount,
    required this.unrefilledSignedInvoiceCount,
    required this.canClose,
    this.yearEndWarning,
  });

  factory PoolBalance.fromJson(Map<String, dynamic> j) => PoolBalance(
        fixedAmount: readDouble(j['fixedAmount']),
        cashInBox: readDouble(j['cashInBox']),
        cashWithPeople: readDouble(j['cashWithPeople']),
        pendingDues: readDouble(j['pendingDues']),
        billsNotYetRefilled: readDouble(j['billsNotYetRefilled']),
        openRequestCount: readInt(j['openRequestCount']),
        waitingBillCount: readInt(j['waitingBillCount']),
        pendingDuesRequestCount: readInt(j['pendingDuesRequestCount']),
        unsignedClosedRequestCount: readInt(j['unsignedClosedRequestCount']),
        unrefilledSignedInvoiceCount: readInt(j['unrefilledSignedInvoiceCount']),
        canClose: readBool(j['canClose']),
        yearEndWarning: readStringOrNull(j['yearEndWarning']),
      );

  final double fixedAmount;
  final double cashInBox;
  final double cashWithPeople;
  final double pendingDues;
  final double billsNotYetRefilled;
  final int openRequestCount;
  final int waitingBillCount;
  final int pendingDuesRequestCount;
  final int unsignedClosedRequestCount;
  final int unrefilledSignedInvoiceCount;
  final bool canClose;
  final String? yearEndWarning;

  /// True when the four parts add up to the fixed amount (to the paisa).
  bool get isBalanced => (cashInBox + cashWithPeople + pendingDues + billsNotYetRefilled - fixedAmount).abs() < 0.005;

  @override
  List<Object?> get props => [fixedAmount, cashInBox, cashWithPeople, pendingDues, billsNotYetRefilled, canClose];
}

class AllowedAccount extends Equatable {
  const AllowedAccount({required this.expenseAccountId, this.accountCode, required this.accountName, required this.isActive});

  factory AllowedAccount.fromJson(Map<String, dynamic> j) => AllowedAccount(
        expenseAccountId: readInt(j['expenseAccountId']),
        accountCode: readStringOrNull(j['accountCode']),
        accountName: readString(j['accountName']),
        isActive: readBool(j['isActive'], true),
      );

  final int expenseAccountId;
  final String? accountCode;
  final String accountName;
  final bool isActive;

  String get display => accountCode == null ? accountName : '$accountCode - $accountName';

  @override
  List<Object?> get props => [expenseAccountId, accountName, isActive];
}

class PoolPolicySummary extends Equatable {
  const PoolPolicySummary({
    required this.perExpenseLimit,
    required this.defaultPersonLimit,
    this.updatedBy,
    this.updatedAt,
    this.lowBalanceAlertPercent = 20,
    this.settlementDueDays = 7,
    this.requireFullCycleClosure = false,
  });

  factory PoolPolicySummary.fromJson(Map<String, dynamic> j) => PoolPolicySummary(
        perExpenseLimit: readDouble(j['perExpenseLimit']),
        defaultPersonLimit: readDouble(j['defaultPersonLimit']),
        updatedBy: readIntOrNull(j['updatedBy']),
        updatedAt: readTimestamp(j['updatedAtUtc']),
        lowBalanceAlertPercent: readInt(j['lowBalanceAlertPercent'], 20),
        settlementDueDays: readInt(j['settlementDueDays'], 7),
        requireFullCycleClosure: readBool(j['requireFullCycleClosure']),
      );

  final double perExpenseLimit;
  final double defaultPersonLimit;
  final int? updatedBy;
  final DateTime? updatedAt;
  final int lowBalanceAlertPercent;
  final int settlementDueDays;
  final bool requireFullCycleClosure;

  @override
  List<Object?> get props => [perExpenseLimit, defaultPersonLimit, updatedAt, lowBalanceAlertPercent, settlementDueDays, requireFullCycleClosure];
}

/// `PoolChangeDto`.
class PoolChange extends Equatable {
  const PoolChange({
    required this.id,
    required this.poolId,
    required this.changeType,
    required this.oldAmount,
    required this.newAmount,
    required this.differenceAmount,
    required this.reason,
    required this.status,
    required this.requestedBy,
    required this.requestedByName,
    this.voucherNumber,
    this.effectiveDate,
    this.instrumentId,
    this.instrumentNumber,
    this.instrumentDate,
    this.requestedAt,
    this.approvedBy,
    this.approvedByName,
    this.approvedAt,
    this.rejectionReason,
    this.journalId,
    this.accountingVoucherNumber,
  });

  factory PoolChange.fromJson(Map<String, dynamic> j) => PoolChange(
        id: readInt(j['id']),
        poolId: readInt(j['poolId']),
        changeType: readEnum(j['changeType'], PoolChangeType.values, PoolChangeType.unknown, (e) => e.wire),
        oldAmount: readDouble(j['oldAmount']),
        newAmount: readDouble(j['newAmount']),
        differenceAmount: readDouble(j['differenceAmount']),
        reason: readString(j['reason']),
        voucherNumber: readStringOrNull(j['voucherNumber']),
        effectiveDate: readDate(j['effectiveDate']),
        instrumentId: readIntOrNull(j['instrumentId']),
        instrumentNumber: readStringOrNull(j['instrumentNumber']),
        instrumentDate: readDate(j['instrumentDate']),
        status: readEnum(j['status'], PoolChangeStatus.values, PoolChangeStatus.unknown, (e) => e.wire),
        requestedBy: readInt(j['requestedBy']),
        requestedByName: readString(j['requestedByName']),
        requestedAt: readTimestamp(j['requestedAtUtc']),
        approvedBy: readIntOrNull(j['approvedBy']),
        approvedByName: readStringOrNull(j['approvedByName']),
        approvedAt: readTimestamp(j['approvedAtUtc']),
        rejectionReason: readStringOrNull(j['rejectionReason']),
        journalId: readIntOrNull(j['journalId']),
        accountingVoucherNumber: readStringOrNull(j['accountingVoucherNumber']),
      );

  final int id;
  final int poolId;
  final PoolChangeType changeType;
  final double oldAmount;
  final double newAmount;
  final double differenceAmount;
  final String reason;
  final String? voucherNumber;
  final DateTime? effectiveDate;
  final int? instrumentId;
  final String? instrumentNumber;
  final DateTime? instrumentDate;
  final PoolChangeStatus status;
  final int requestedBy;
  final String requestedByName;
  final DateTime? requestedAt;
  final int? approvedBy;
  final String? approvedByName;
  final DateTime? approvedAt;
  final String? rejectionReason;
  final int? journalId;
  final String? accountingVoucherNumber;

  @override
  List<Object?> get props => [id, status, newAmount, approvedAt];
}

/// `PoolDetailDto`.
class PoolDetail extends Equatable {
  const PoolDetail({
    required this.id,
    required this.companyId,
    required this.branchId,
    required this.name,
    required this.fixedAmount,
    required this.status,
    required this.currencyCode,
    required this.currencySymbol,
    required this.decimalPrecision,
    required this.custodianUserId,
    required this.custodianName,
    required this.advanceAccountId,
    required this.advanceAccountName,
    required this.fundingBookId,
    required this.fundingBookName,
    required this.fundingBookType,
    required this.refillBookId,
    required this.refillBookName,
    required this.refillBookType,
    required this.balance,
    required this.allowedAccounts,
    required this.policy,
    this.fundingVoucherNumber,
    this.fundingDate,
    this.fundingInstrumentId,
    this.fundingInstrumentNumber,
    this.fundingInstrumentDate,
    this.fundingJournalId,
    this.fundingAccountingVoucherNumber,
    this.fundedBy,
    this.fundedAt,
    this.custodianSignedBy,
    this.custodianSignedAt,
    this.openChange,
    this.createdAt,
    this.updatedAt,
  });

  factory PoolDetail.fromJson(Map<String, dynamic> j) => PoolDetail(
        id: readInt(j['id']),
        companyId: readInt(j['companyId']),
        branchId: readInt(j['branchId']),
        name: readString(j['name']),
        fixedAmount: readDouble(j['fixedAmount']),
        status: readEnum(j['status'], PoolStatus.values, PoolStatus.unknown, (e) => e.wire),
        currencyCode: readString(j['currencyCode']),
        currencySymbol: readString(j['currencySymbol']),
        decimalPrecision: readInt(j['decimalPrecision'], 2),
        custodianUserId: readInt(j['custodianUserId']),
        custodianName: readString(j['custodianName']),
        advanceAccountId: readInt(j['advanceAccountId']),
        advanceAccountName: readString(j['advanceAccountName']),
        fundingBookId: readInt(j['fundingBookId']),
        fundingBookName: readString(j['fundingBookName']),
        fundingBookType: readEnum(j['fundingBookType'], BookType.values, BookType.unknown, (e) => e.wire),
        refillBookId: readInt(j['refillBookId']),
        refillBookName: readString(j['refillBookName']),
        refillBookType: readEnum(j['refillBookType'], BookType.values, BookType.unknown, (e) => e.wire),
        fundingVoucherNumber: readStringOrNull(j['fundingVoucherNumber']),
        fundingDate: readDate(j['fundingDate']),
        fundingInstrumentId: readIntOrNull(j['fundingInstrumentId']),
        fundingInstrumentNumber: readStringOrNull(j['fundingInstrumentNumber']),
        fundingInstrumentDate: readDate(j['fundingInstrumentDate']),
        fundingJournalId: readIntOrNull(j['fundingJournalId']),
        fundingAccountingVoucherNumber: readStringOrNull(j['fundingAccountingVoucherNumber']),
        fundedBy: readIntOrNull(j['fundedBy']),
        fundedAt: readTimestamp(j['fundedAtUtc']),
        custodianSignedBy: readIntOrNull(j['custodianSignedBy']),
        custodianSignedAt: readTimestamp(j['custodianSignedAtUtc']),
        balance: PoolBalance.fromJson(readMap(j['balance'])),
        allowedAccounts: readList(j['allowedAccounts']).map(AllowedAccount.fromJson).toList(),
        policy: PoolPolicySummary.fromJson(readMap(j['policy'])),
        openChange: j['openChange'] is Map ? PoolChange.fromJson(readMap(j['openChange'])) : null,
        createdAt: readTimestamp(j['createdAtUtc']),
        updatedAt: readTimestamp(j['updatedAtUtc']),
      );

  final int id;
  final int companyId;
  final int branchId;
  final String name;
  final double fixedAmount;
  final PoolStatus status;
  final String currencyCode;
  final String currencySymbol;
  final int decimalPrecision;
  final int custodianUserId;
  final String custodianName;
  final int advanceAccountId;
  final String advanceAccountName;
  final int fundingBookId;
  final String fundingBookName;
  final BookType fundingBookType;
  final int refillBookId;
  final String refillBookName;
  final BookType refillBookType;
  final String? fundingVoucherNumber;
  final DateTime? fundingDate;
  final int? fundingInstrumentId;
  final String? fundingInstrumentNumber;
  final DateTime? fundingInstrumentDate;
  final int? fundingJournalId;
  final String? fundingAccountingVoucherNumber;
  final int? fundedBy;
  final DateTime? fundedAt;
  final int? custodianSignedBy;
  final DateTime? custodianSignedAt;
  final PoolBalance balance;
  final List<AllowedAccount> allowedAccounts;
  final PoolPolicySummary policy;
  final PoolChange? openChange;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isActive => status == PoolStatus.active;

  @override
  List<Object?> get props => [id, status, fixedAmount, balance, openChange, updatedAt];
}
