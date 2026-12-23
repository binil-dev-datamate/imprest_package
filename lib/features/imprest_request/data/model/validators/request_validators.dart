import 'package:imprest_cash/core/errors/exceptions.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/features/imprest_request/data/model/api/request_requests.dart';

abstract final class RequestValidators {
  static void create(CreateRequestReq req) {
    if (req.amount <= 0) throw ValidationException('Enter an amount more than zero.');
    if (req.purpose.trim().length < 3) throw ValidationException('Enter the purpose (at least 3 characters).');
    if (req.departmentCostCentreId <= 0) throw ValidationException('Choose the department.');
  }

  /// Bills + cash returned cannot be more than the cash taken.
  static void closure(RequestDetail r, double verifiedBills, double? cashReturned) {
    if (cashReturned == null || cashReturned < 0) throw ValidationException('Enter the cash returned (0 if none).');
    if (verifiedBills + cashReturned > r.amount + 0.004) {
      throw ValidationException('Accepted bills plus cash returned cannot be more than the cash taken.');
    }
  }

  static void settleDues(RequestDetail r, double? amount) {
    if (amount == null || amount <= 0) throw ValidationException('Enter the amount paid.');
    if (amount > r.pendingDues + 0.004) throw ValidationException('Amount paid cannot be more than the pending dues.');
  }
}
