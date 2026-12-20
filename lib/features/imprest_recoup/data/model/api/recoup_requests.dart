import 'package:imprest_cash/core/imprest/instrument_input.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';

/// `CreateRecoupRequest`. [bookId] null means the pool's refill book.
class CreateRecoupReq {
  const CreateRecoupReq({required this.type, this.bookId, this.refillDate, this.instrument = const InstrumentInput(), this.remarks});

  final String type;
  final int? bookId;
  final DateTime? refillDate;
  final InstrumentInput instrument;
  final String? remarks;

  Map<String, dynamic> toJson() => {
        'type': type,
        'bookId': bookId,
        if (refillDate != null) 'refillDate': formatApiDate(refillDate!),
        ...instrument.toJson(),
        if (remarks?.trim().isNotEmpty ?? false) 'remarks': remarks!.trim(),
      };
}
