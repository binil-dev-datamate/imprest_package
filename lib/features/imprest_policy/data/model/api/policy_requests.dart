/// `UpdatePoolPolicyRequest`. The three alert and refill fields are
/// optional; omitting one keeps the stored value.
class UpdatePolicyReq {
  const UpdatePolicyReq({
    required this.perExpenseLimit,
    required this.defaultPersonLimit,
    this.lowBalanceAlertPercent,
    this.settlementDueDays,
    this.requireFullCycleClosure,
  });

  final double perExpenseLimit;
  final double defaultPersonLimit;
  final int? lowBalanceAlertPercent;
  final int? settlementDueDays;
  final bool? requireFullCycleClosure;

  Map<String, dynamic> toJson() => {
        'perExpenseLimit': perExpenseLimit,
        'defaultPersonLimit': defaultPersonLimit,
        if (lowBalanceAlertPercent != null) 'lowBalanceAlertPercent': lowBalanceAlertPercent,
        if (settlementDueDays != null) 'settlementDueDays': settlementDueDays,
        if (requireFullCycleClosure != null) 'requireFullCycleClosure': requireFullCycleClosure,
      };
}
