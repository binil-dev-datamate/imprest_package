import 'package:imprest_cash/core/errors/exceptions.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_pool/data/model/api/pool_requests.dart';

/// Client-side checks that mirror the contract; the server re-checks all.
abstract final class PoolValidators {
  static const maxAmount = 999999999999.99;

  static void createPool({
    required String name,
    required double? fixedAmount,
    required int? custodianUserId,
    required int? advanceAccountId,
    required int? fundingBookId,
    required int? refillBookId,
    required List<int> expenseAccountIds,
  }) {
    final trimmed = name.trim();
    if (trimmed.length < 3 || trimmed.length > 150) throw ValidationException('Pool name must be 3 to 150 characters.');
    if (fixedAmount == null || fixedAmount <= 0 || fixedAmount > maxAmount) {
      throw ValidationException('Enter a fixed amount more than zero.');
    }
    if (custodianUserId == null) throw ValidationException('Choose the custodian.');
    if (advanceAccountId == null) throw ValidationException('Choose the advance account.');
    if (fundingBookId == null) throw ValidationException('Choose the funding book.');
    if (refillBookId == null) throw ValidationException('Choose the refill book.');
    if (expenseAccountIds.isEmpty) throw ValidationException('Choose at least one expense account.');
  }

  static void instrument(BookType bookType, InstrumentInput input) {
    if (bookType.needsInstrument) {
      if (input.instrumentId == null) throw ValidationException('Choose the instrument for the bank book.');
      if (input.instrumentNumber?.trim().isEmpty ?? true) throw ValidationException('Enter the instrument number.');
      if (input.instrumentDate == null) throw ValidationException('Enter the instrument date.');
    }
  }

  static void change({required PoolChangeType type, required double fixedAmount, required double? newAmount, required String reason}) {
    if (reason.trim().length < 3) throw ValidationException('Enter the reason (at least 3 characters).');
    switch (type) {
      case PoolChangeType.increase:
        if (newAmount == null || newAmount <= fixedAmount) throw ValidationException('New amount must be more than the current fixed amount.');
      case PoolChangeType.decrease:
        if (newAmount == null || newAmount <= 0 || newAmount >= fixedAmount) {
          throw ValidationException('New amount must be less than the current fixed amount and more than zero.');
        }
      case PoolChangeType.close:
      case PoolChangeType.unknown:
        break;
    }
  }

  static void rejectionReason(String reason) {
    if (reason.trim().length < 3) throw ValidationException('Enter the rejection reason (at least 3 characters).');
  }
}
