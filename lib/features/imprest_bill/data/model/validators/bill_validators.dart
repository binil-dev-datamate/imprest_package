import 'package:imprest_cash/core/errors/exceptions.dart';
import 'package:imprest_cash/features/imprest_bill/data/entities/bill_entities.dart';
import 'package:imprest_cash/features/imprest_bill/data/model/api/bill_requests.dart';

abstract final class BillValidators {
  static void save(SaveBillReq req, {required DateTime? issuedDate, required bool isUpdate, DateTime? today}) {
    final now = today ?? DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    if (req.billNumber.trim().isEmpty) throw ValidationException('Enter the bill number.');
    final date = req.billDate;
    if (date == null) throw ValidationException('Enter the bill date.');
    if (date.isAfter(todayDate)) throw ValidationException('Bill date cannot be in the future.');
    if (issuedDate != null && date.isBefore(issuedDate)) throw ValidationException('Bill date cannot be before the cash was issued.');
    if (req.usage.trim().isEmpty) throw ValidationException('Enter what the money was used for.');
    if (req.lines.isEmpty) throw ValidationException('Add at least one line.');
    for (var i = 0; i < req.lines.length; i++) {
      if (req.lines[i].description.trim().isEmpty) throw ValidationException('Line ${i + 1} needs a description.');
      if ((req.lines[i].amount ?? 0) <= 0) throw ValidationException('Line ${i + 1} needs an amount more than zero.');
    }
    if (!isUpdate && req.attachments.isEmpty) throw ValidationException('Attach at least one photo or PDF of the bill.');
    for (final a in req.attachments) {
      if (!AttachmentInput.allowedMimeTypes.contains(a.mimeType)) {
        throw ValidationException('${a.fileName} is not a JPEG, PNG, WebP or PDF file.');
      }
      if (a.sizeBytes > AttachmentInput.maxBytes) throw ValidationException('${a.fileName} is larger than 10 MB.');
    }
    if (!req.certified) throw ValidationException('Certify that the expense is genuine.');
    if (!req.paperBillReceived) throw ValidationException('Confirm the paper bill was handed over.');
  }

  static void verify(Bill bill, VerifyBillReq req, Set<int> allowedAccountIds) {
    if (!req.isAccept) {
      if ((req.returnReason ?? '').trim().length < 3) throw ValidationException('Enter why the bill is returned (at least 3 characters).');
      return;
    }
    for (final line in bill.lines) {
      final account = req.lineAccounts[line.id] ?? req.defaultExpenseAccountId;
      if (account == null) throw ValidationException('Choose an expense account for line ${line.slNo}.');
      if (allowedAccountIds.isNotEmpty && !allowedAccountIds.contains(account)) {
        throw ValidationException('Line ${line.slNo} uses an account this pool may not pay.');
      }
    }
  }
}
