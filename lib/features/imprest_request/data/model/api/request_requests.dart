/// `CreateImprestRequestDto`.
class CreateRequestReq {
  const CreateRequestReq({required this.amount, required this.purpose, required this.departmentCostCentreId, this.place});

  final double amount;
  final String purpose;
  final int departmentCostCentreId;
  final String? place;

  Map<String, dynamic> toJson() => {
        'amount': amount,
        'purpose': purpose.trim(),
        'departmentCostCentreId': departmentCostCentreId,
        if (place?.trim().isNotEmpty ?? false) 'place': place!.trim(),
      };
}

/// Optional `{ remarks }` / `{ reason }` bodies.
Map<String, dynamic> remarksBody(String? remarks, {String key = 'remarks'}) =>
    {if (remarks?.trim().isNotEmpty ?? false) key: remarks!.trim()};

/// `CloseRequestDto`.
Map<String, dynamic> closureBody(double cashReturned, String? remarks) => {'cashReturned': cashReturned, ...remarksBody(remarks)};

/// `SettleDuesRequest`.
Map<String, dynamic> settleDuesBody(double amountPaid, String? remarks) => {'amountPaid': amountPaid, ...remarksBody(remarks)};
