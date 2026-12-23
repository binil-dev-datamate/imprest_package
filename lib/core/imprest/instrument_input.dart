import 'package:imprest_cash/core/network/imprest_api_client.dart';

/// Instrument fields shared by funding, changes and refills. Required for a
/// BANK book, omitted for a CASH book (contract section 2).
class InstrumentInput {
  const InstrumentInput({this.instrumentId, this.instrumentNumber, this.instrumentDate});

  final int? instrumentId;
  final String? instrumentNumber;
  final DateTime? instrumentDate;

  bool get isEmpty => instrumentId == null && (instrumentNumber?.trim().isEmpty ?? true) && instrumentDate == null;

  Map<String, dynamic> toJson() => {
        if (instrumentId != null) 'instrumentId': instrumentId,
        if (instrumentNumber?.trim().isNotEmpty ?? false) 'instrumentNumber': instrumentNumber!.trim(),
        if (instrumentDate != null) 'instrumentDate': formatApiDate(instrumentDate!),
      };
}
