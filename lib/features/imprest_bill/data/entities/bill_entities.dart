import 'package:equatable/equatable.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/json_read.dart';

class BillLine extends Equatable {
  const BillLine({required this.id, required this.slNo, required this.description, required this.amount, this.expenseAccountId, this.expenseAccountName});

  factory BillLine.fromJson(Map<String, dynamic> j) => BillLine(
        id: readInt(j['id']),
        slNo: readInt(j['slNo']),
        description: readString(j['description']),
        amount: readDouble(j['amount']),
        expenseAccountId: readIntOrNull(j['expenseAccountId']),
        expenseAccountName: readStringOrNull(j['expenseAccountName']),
      );

  final int id;
  final int slNo;
  final String description;
  final double amount;
  final int? expenseAccountId;
  final String? expenseAccountName;

  @override
  List<Object?> get props => [id, description, amount, expenseAccountId];
}

class BillAttachment extends Equatable {
  const BillAttachment({required this.id, required this.fileName, required this.mimeType, required this.sizeBytes, this.sha256, this.scannedAt});

  factory BillAttachment.fromJson(Map<String, dynamic> j) => BillAttachment(
        id: readInt(j['id']),
        fileName: readString(j['fileName']),
        mimeType: readString(j['mimeType']),
        sizeBytes: readInt(j['sizeBytes']),
        sha256: readStringOrNull(j['sha256']),
        scannedAt: readTimestamp(j['scannedAtUtc']),
      );

  final int id;
  final String fileName;
  final String mimeType;
  final int sizeBytes;
  final String? sha256;
  final DateTime? scannedAt;

  bool get isPdf => mimeType == 'application/pdf';

  @override
  List<Object?> get props => [id, fileName, sizeBytes];
}

/// `BillDetailDto`.
class Bill extends Equatable {
  const Bill({
    required this.id,
    required this.requestId,
    required this.billNumber,
    required this.total,
    required this.usage,
    required this.certified,
    required this.paperBillReceived,
    required this.status,
    required this.lines,
    required this.attachments,
    this.billDate,
    this.place,
    this.verifiedBy,
    this.verifiedByName,
    this.verifiedAt,
    this.returnReason,
    this.createdAt,
    this.updatedAt,
  });

  factory Bill.fromJson(Map<String, dynamic> j) => Bill(
        id: readInt(j['id']),
        requestId: readInt(j['requestId']),
        billNumber: readString(j['billNumber']),
        billDate: readDate(j['billDate']),
        total: readDouble(j['total']),
        usage: readString(j['usage']),
        place: readStringOrNull(j['place']),
        certified: readBool(j['certified']),
        paperBillReceived: readBool(j['paperBillReceived']),
        status: readEnum(j['status'], BillStatus.values, BillStatus.unknown, (e) => e.wire),
        verifiedBy: readIntOrNull(j['verifiedBy']),
        verifiedByName: readStringOrNull(j['verifiedByName']),
        verifiedAt: readTimestamp(j['verifiedAtUtc']),
        returnReason: readStringOrNull(j['returnReason']),
        lines: readList(j['lines']).map(BillLine.fromJson).toList(),
        attachments: readList(j['attachments']).map(BillAttachment.fromJson).toList(),
        createdAt: readTimestamp(j['createdAtUtc']),
        updatedAt: readTimestamp(j['updatedAtUtc']),
      );

  final int id;
  final int requestId;
  final String billNumber;
  final DateTime? billDate;
  final double total;
  final String usage;
  final String? place;
  final bool certified;
  final bool paperBillReceived;
  final BillStatus status;
  final int? verifiedBy;
  final String? verifiedByName;
  final DateTime? verifiedAt;
  final String? returnReason;
  final List<BillLine> lines;
  final List<BillAttachment> attachments;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  @override
  List<Object?> get props => [id, status, total, updatedAt];
}
