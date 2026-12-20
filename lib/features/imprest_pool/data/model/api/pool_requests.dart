import 'package:imprest_cash/core/imprest/instrument_input.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';

export 'package:imprest_cash/core/imprest/instrument_input.dart';

/// `CreatePoolRequest`.
class CreatePoolReq {
  const CreatePoolReq({
    required this.name,
    required this.fixedAmount,
    required this.custodianUserId,
    required this.advanceAccountId,
    required this.fundingBookId,
    required this.refillBookId,
    required this.allowedExpenseAccountIds,
  });

  final String name;
  final double fixedAmount;
  final int custodianUserId;
  final int advanceAccountId;
  final int fundingBookId;
  final int refillBookId;
  final List<int> allowedExpenseAccountIds;

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'fixedAmount': fixedAmount,
        'custodianUserId': custodianUserId,
        'advanceAccountId': advanceAccountId,
        'fundingBookId': fundingBookId,
        'refillBookId': refillBookId,
        'allowedExpenseAccountIds': allowedExpenseAccountIds,
      };
}

/// `FundPoolRequest`.
class FundPoolReq {
  const FundPoolReq({this.fundingDate, this.instrument = const InstrumentInput(), this.remarks});

  final DateTime? fundingDate;
  final InstrumentInput instrument;
  final String? remarks;

  Map<String, dynamic> toJson() => {
        if (fundingDate != null) 'fundingDate': formatApiDate(fundingDate!),
        ...instrument.toJson(),
        if (remarks?.trim().isNotEmpty ?? false) 'remarks': remarks!.trim(),
      };
}

/// `CreatePoolChangeRequest`.
class CreatePoolChangeReq {
  const CreatePoolChangeReq({required this.changeType, required this.newAmount, required this.reason, this.instrument = const InstrumentInput()});

  final String changeType;
  final double newAmount;
  final String reason;
  final InstrumentInput instrument;

  Map<String, dynamic> toJson() => {
        'changeType': changeType,
        'newAmount': newAmount,
        'reason': reason.trim(),
        ...instrument.toJson(),
      };
}

/// `DecidePoolChangeRequest`.
class DecidePoolChangeReq {
  const DecidePoolChangeReq.approve({this.effectiveDate, this.instrument = const InstrumentInput()})
      : decision = 'Approve',
        rejectionReason = null;

  const DecidePoolChangeReq.reject(String this.rejectionReason)
      : decision = 'Reject',
        effectiveDate = null,
        instrument = const InstrumentInput();

  final String decision;
  final String? rejectionReason;
  final DateTime? effectiveDate;
  final InstrumentInput instrument;

  Map<String, dynamic> toJson() => {
        'decision': decision,
        'rejectionReason': rejectionReason?.trim(),
        if (effectiveDate != null) 'effectiveDate': formatApiDate(effectiveDate!),
        ...instrument.toJson(),
      };
}
