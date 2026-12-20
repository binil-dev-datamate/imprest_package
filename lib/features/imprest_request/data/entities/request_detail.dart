import 'package:equatable/equatable.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/json_read.dart';

/// `RequestDetailDto`.
class RequestDetail extends Equatable {
  const RequestDetail({
    required this.id,
    required this.number,
    required this.poolId,
    required this.requesterUserId,
    required this.requesterName,
    required this.amount,
    required this.purpose,
    required this.departmentCostCentreId,
    required this.departmentName,
    required this.status,
    required this.cashReturned,
    required this.pendingDues,
    this.companyId,
    this.branchId,
    this.place,
    this.requestDate,
    this.issuedBy,
    this.issuedByName,
    this.issuedAt,
    this.issuedDate,
    this.voucherNumber,
    this.receivedSignedAt,
    this.receiptRecordedBy,
    this.closedAt,
    this.closureNumber,
    this.signedBy,
    this.signedByName,
    this.signedAt,
    this.recoupId,
    this.cancelledAt,
    this.cancelReason,
    this.createdAt,
    this.updatedAt,
  });

  factory RequestDetail.fromJson(Map<String, dynamic> j) => RequestDetail(
        id: readInt(j['id']),
        companyId: readIntOrNull(j['companyId']),
        branchId: readIntOrNull(j['branchId']),
        number: readString(j['number']),
        poolId: readInt(j['poolId']),
        requesterUserId: readInt(j['requesterUserId']),
        requesterName: readString(j['requesterName']),
        amount: readDouble(j['amount']),
        purpose: readString(j['purpose']),
        departmentCostCentreId: readInt(j['departmentCostCentreId']),
        departmentName: readString(j['departmentName']),
        place: readStringOrNull(j['place']),
        requestDate: readDate(j['requestDate']),
        status: readEnum(j['status'], RequestStatus.values, RequestStatus.unknown, (e) => e.wire),
        issuedBy: readIntOrNull(j['issuedBy']),
        issuedByName: readStringOrNull(j['issuedByName']),
        issuedAt: readTimestamp(j['issuedAtUtc']),
        issuedDate: readDate(j['issuedDate']),
        voucherNumber: readStringOrNull(j['voucherNumber']),
        receivedSignedAt: readTimestamp(j['receivedSignedAtUtc']),
        receiptRecordedBy: readIntOrNull(j['receiptRecordedBy']),
        cashReturned: readDouble(j['cashReturned']),
        pendingDues: readDouble(j['pendingDues']),
        closedAt: readTimestamp(j['closedAtUtc']),
        closureNumber: readStringOrNull(j['closureNumber']),
        signedBy: readIntOrNull(j['signedBy']),
        signedByName: readStringOrNull(j['signedByName']),
        signedAt: readTimestamp(j['signedAtUtc']),
        recoupId: readIntOrNull(j['recoupId']),
        cancelledAt: readTimestamp(j['cancelledAtUtc']),
        cancelReason: readStringOrNull(j['cancelReason']),
        createdAt: readTimestamp(j['createdAtUtc']),
        updatedAt: readTimestamp(j['updatedAtUtc']),
      );

  final int id;
  final int? companyId;
  final int? branchId;
  final String number;
  final int poolId;
  final int requesterUserId;
  final String requesterName;
  final double amount;
  final String purpose;
  final int departmentCostCentreId;
  final String departmentName;
  final String? place;
  final DateTime? requestDate;
  final RequestStatus status;
  final int? issuedBy;
  final String? issuedByName;
  final DateTime? issuedAt;
  final DateTime? issuedDate;
  final String? voucherNumber;
  final DateTime? receivedSignedAt;
  final int? receiptRecordedBy;
  final double cashReturned;
  final double pendingDues;
  final DateTime? closedAt;
  final String? closureNumber;
  final int? signedBy;
  final String? signedByName;
  final DateTime? signedAt;
  final int? recoupId;
  final DateTime? cancelledAt;
  final String? cancelReason;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasDues => pendingDues > 0.004;

  /// Days since cash was issued (for the overdue alert).
  int? daysOpen(DateTime today) => issuedDate == null ? null : DateTime(today.year, today.month, today.day).difference(issuedDate!).inDays;

  @override
  List<Object?> get props => [id, status, pendingDues, cashReturned, receivedSignedAt, updatedAt];
}
