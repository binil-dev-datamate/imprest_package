import 'package:imprest_cash/core/errors/exceptions.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/api/policy_requests.dart';

abstract final class PolicyValidators {
  static void update(UpdatePolicyReq req) {
    if (req.perExpenseLimit <= 0) throw ValidationException('Per-expense limit must be more than zero.');
    if (req.defaultPersonLimit <= 0) throw ValidationException('Default person limit must be more than zero.');
    if (req.perExpenseLimit > req.defaultPersonLimit) {
      throw ValidationException('Per-expense limit cannot be more than the person limit.');
    }
    final pct = req.lowBalanceAlertPercent;
    if (pct != null && (pct < 1 || pct > 100)) throw ValidationException('Low cash alert must be 1 to 100 percent.');
    final days = req.settlementDueDays;
    if (days != null && (days < 1 || days > 90)) throw ValidationException('Settlement days must be 1 to 90.');
  }

  static void personLimit(double? amount) {
    if (amount == null || amount <= 0) throw ValidationException('Limit must be more than zero.');
  }
}
