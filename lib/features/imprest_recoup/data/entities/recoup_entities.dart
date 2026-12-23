import 'package:equatable/equatable.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/json_read.dart';

class RecoupIncludedRequest extends Equatable {
  const RecoupIncludedRequest({
    required this.requestId,
    required this.requestNumber,
    required this.requesterName,
    required this.cashTaken,
    required this.verifiedBillsTotal,
    required this.cashReturned,
    this.closureNumber,
    this.requesterUserId,
    this.departmentName,
  });

  factory RecoupIncludedRequest.fromJson(Map<String, dynamic> j) => RecoupIncludedRequest(
        requestId: readInt(j['requestId']),
        requestNumber: readString(j['requestNumber']),
        closureNumber: readStringOrNull(j['closureNumber']),
        requesterUserId: readIntOrNull(j['requesterUserId']),
        requesterName: readString(j['requesterName']),
        departmentName: readStringOrNull(j['departmentName']),
        cashTaken: readDouble(j['cashTaken']),
        verifiedBillsTotal: readDouble(j['verifiedBillsTotal']),
        cashReturned: readDouble(j['cashReturned']),
      );

  final int requestId;
  final String requestNumber;
  final String? closureNumber;
  final int? requesterUserId;
  final String requesterName;
  final String? departmentName;
  final double cashTaken;
  final double verifiedBillsTotal;
  final double cashReturned;

  @override
  List<Object?> get props => [requestId, verifiedBillsTotal];
}

class RecoupExpense extends Equatable {
  const RecoupExpense({required this.expenseAccountId, required this.expenseAccountName, required this.amount});

  factory RecoupExpense.fromJson(Map<String, dynamic> j) => RecoupExpense(
        expenseAccountId: readInt(j['expenseAccountId']),
        expenseAccountName: readString(j['expenseAccountName']),
        amount: readDouble(j['amount']),
      );

  final int expenseAccountId;
  final String expenseAccountName;
  final double amount;

  @override
  List<Object?> get props => [expenseAccountId, amount];
}

/// `RecoupDetailDto`.
class Recoup extends Equatable {
  const Recoup({
    required this.id,
    required this.number,
    required this.poolId,
    required this.type,
    required this.bookId,
    required this.bookName,
    required this.bookType,
    required this.amount,
    required this.status,
    required this.includedRequestCount,
    required this.includedRequests,
    required this.expenseSummary,
    this.instrumentId,
    this.instrumentNumber,
    this.instrumentDate,
    this.refillDate,
    this.remarks,
    this.journalId,
    this.accountingVoucherNumber,
    this.createdBy,
    this.createdByName,
    this.createdAt,
    this.postedAt,
    this.cancelledBy,
    this.cancelledByName,
    this.cancelledAt,
    this.cancelReason,
  });

  factory Recoup.fromJson(Map<String, dynamic> j) => Recoup(
        id: readInt(j['id']),
        number: readString(j['number']),
        poolId: readInt(j['poolId']),
        type: readEnum(j['type'], RecoupType.values, RecoupType.unknown, (e) => e.wire),
        bookId: readInt(j['bookId']),
        bookName: readString(j['bookName']),
        bookType: readEnum(j['bookType'], BookType.values, BookType.unknown, (e) => e.wire),
        instrumentId: readIntOrNull(j['instrumentId']),
        instrumentNumber: readStringOrNull(j['instrumentNumber']),
        instrumentDate: readDate(j['instrumentDate']),
        amount: readDouble(j['amount']),
        refillDate: readDate(j['refillDate']),
        status: readEnum(j['status'], RecoupStatus.values, RecoupStatus.unknown, (e) => e.wire),
        includedRequestCount: readInt(j['includedRequestCount']),
        remarks: readStringOrNull(j['remarks']),
        journalId: readIntOrNull(j['journalId']),
        accountingVoucherNumber: readStringOrNull(j['accountingVoucherNumber']),
        createdBy: readIntOrNull(j['createdBy']),
        createdByName: readStringOrNull(j['createdByName']),
        createdAt: readTimestamp(j['createdAtUtc']),
        postedAt: readTimestamp(j['postedAtUtc']),
        cancelledBy: readIntOrNull(j['cancelledBy']),
        cancelledByName: readStringOrNull(j['cancelledByName']),
        cancelledAt: readTimestamp(j['cancelledAtUtc']),
        cancelReason: readStringOrNull(j['cancelReason']),
        includedRequests: readList(j['includedRequests']).map(RecoupIncludedRequest.fromJson).toList(),
        expenseSummary: readList(j['expenseSummary']).map(RecoupExpense.fromJson).toList(),
      );

  final int id;
  final String number;
  final int poolId;
  final RecoupType type;
  final int bookId;
  final String bookName;
  final BookType bookType;
  final int? instrumentId;
  final String? instrumentNumber;
  final DateTime? instrumentDate;
  final double amount;
  final DateTime? refillDate;
  final RecoupStatus status;
  final int includedRequestCount;
  final String? remarks;
  final int? journalId;
  final String? accountingVoucherNumber;
  final int? createdBy;
  final String? createdByName;
  final DateTime? createdAt;
  final DateTime? postedAt;
  final int? cancelledBy;
  final String? cancelledByName;
  final DateTime? cancelledAt;
  final String? cancelReason;
  final List<RecoupIncludedRequest> includedRequests;
  final List<RecoupExpense> expenseSummary;

  @override
  List<Object?> get props => [id, status, amount, cancelledAt];
}
