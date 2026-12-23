import 'package:imprest_cash/core/network/imprest_api_client.dart';

class BillLineInput {
  const BillLineInput(this.description, this.amount);
  final String description;
  final double? amount;

  Map<String, dynamic> toJson() => {'description': description.trim(), 'amount': amount ?? 0};
}

/// `BillAttachmentInputDto`.
class AttachmentInput {
  const AttachmentInput({required this.fileName, required this.mimeType, required this.base64Content, required this.sizeBytes});

  final String fileName;
  final String mimeType;
  final String base64Content;
  final int sizeBytes;

  static const allowedMimeTypes = {'image/jpeg', 'image/png', 'image/webp', 'application/pdf'};
  static const maxBytes = 10 * 1024 * 1024;

  static String? mimeFor(String fileName) => switch (fileName.split('.').last.toLowerCase()) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        'pdf' => 'application/pdf',
        _ => null,
      };

  Map<String, dynamic> toJson() => {'fileName': fileName, 'mimeType': mimeType, 'base64Content': base64Content};
}

/// `SubmitBillRequest` (new bill) and `UpdateBillRequest` (edit: the
/// attachments go as `newAttachments` and are added to the existing ones).
class SaveBillReq {
  const SaveBillReq({
    required this.billNumber,
    required this.billDate,
    required this.usage,
    required this.place,
    required this.certified,
    required this.paperBillReceived,
    required this.lines,
    required this.attachments,
  });

  final String billNumber;
  final DateTime? billDate;
  final String usage;
  final String? place;
  final bool certified;
  final bool paperBillReceived;
  final List<BillLineInput> lines;
  final List<AttachmentInput> attachments;

  double get total => lines.fold(0, (s, l) => s + (l.amount ?? 0));

  Map<String, dynamic> toJson({required bool isUpdate}) => {
        'billNumber': billNumber.trim(),
        'billDate': billDate == null ? null : formatApiDate(billDate!),
        'usage': usage.trim(),
        if (place?.trim().isNotEmpty ?? false) 'place': place!.trim(),
        'certified': certified,
        'paperBillReceived': paperBillReceived,
        'lines': lines.map((l) => l.toJson()).toList(),
        if (isUpdate)
          'newAttachments': attachments.isEmpty ? null : attachments.map((a) => a.toJson()).toList()
        else
          'attachments': attachments.map((a) => a.toJson()).toList(),
      };
}

/// `VerifyBillRequest`.
class VerifyBillReq {
  const VerifyBillReq.accept({this.defaultExpenseAccountId, this.lineAccounts = const {}})
      : decision = 'Accept',
        returnReason = null;

  const VerifyBillReq.returnBill(String this.returnReason)
      : decision = 'Return',
        defaultExpenseAccountId = null,
        lineAccounts = const {};

  final String decision;
  final String? returnReason;
  final int? defaultExpenseAccountId;

  /// billLineId -> expenseAccountId.
  final Map<int, int> lineAccounts;

  bool get isAccept => decision == 'Accept';

  Map<String, dynamic> toJson() => {
        'decision': decision,
        'returnReason': returnReason?.trim(),
        'defaultExpenseAccountId': defaultExpenseAccountId,
        'lineAccounts': [
          for (final e in lineAccounts.entries) {'billLineId': e.key, 'expenseAccountId': e.value}
        ],
      };
}
