import 'package:imprest_cash/core/errors/exceptions.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_recoup/data/model/api/recoup_requests.dart';

abstract final class RecoupValidators {
  /// [earliestDate] is the latest issue date of the included requests; the
  /// server also checks bill dates, the open year and the lock date.
  static void create(CreateRecoupReq req,
      {required BookType bookType, required int eligibleCount, DateTime? earliestDate, DateTime? today}) {
    if (eligibleCount == 0) throw ValidationException('No signed invoices are waiting for a refill.');
    final now = today ?? DateTime.now();
    final date = req.refillDate;
    if (date != null && date.isAfter(DateTime(now.year, now.month, now.day))) {
      throw ValidationException('Refill date cannot be in the future.');
    }
    if (date != null && earliestDate != null && date.isBefore(earliestDate)) {
      throw ValidationException('Refill date cannot be before the cash in this refill was issued.');
    }
    if (req.type == RecoupType.emergency.wire && (req.remarks?.trim().length ?? 0) < 3) {
      throw ValidationException('Enter the reason for an emergency refill (at least 3 characters).');
    }
    if (bookType.needsInstrument) {
      if (req.instrument.instrumentId == null) throw ValidationException('Choose the instrument for the bank book.');
      if (req.instrument.instrumentNumber?.trim().isEmpty ?? true) throw ValidationException('Enter the instrument number.');
      if (req.instrument.instrumentDate == null) throw ValidationException('Enter the instrument date.');
    }
  }

  static void cancel(String reason) {
    if (reason.trim().length < 3) throw ValidationException('Enter the cancel reason (at least 3 characters).');
  }
}
