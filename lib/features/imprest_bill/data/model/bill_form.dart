import 'package:flutter/material.dart';
import 'package:imprest_cash/features/imprest_bill/data/entities/bill_entities.dart';
import 'package:imprest_cash/features/imprest_bill/data/model/api/bill_requests.dart';

/// One editable bill line with its controllers and focus nodes (same
/// pattern as the Cash Book transaction form).
class BillLineForm {
  BillLineForm({String description = '', double? amount})
      : description = TextEditingController(text: description),
        amount = TextEditingController(text: amount == null ? '' : amount.toStringAsFixed(2));

  final TextEditingController description;
  final TextEditingController amount;
  final FocusNode descriptionFocus = FocusNode();
  final FocusNode amountFocus = FocusNode();

  double? get amountValue => double.tryParse(amount.text.trim().replaceAll(',', ''));

  void dispose() {
    description.dispose();
    amount.dispose();
    descriptionFocus.dispose();
    amountFocus.dispose();
  }
}

/// Form state for the bill entry screen.
class BillForm {
  BillForm({Bill? existing})
      : billNumber = TextEditingController(text: existing?.billNumber ?? ''),
        usage = TextEditingController(text: existing?.usage ?? ''),
        place = TextEditingController(text: existing?.place ?? ''),
        billDate = existing?.billDate ?? DateUtils.dateOnly(DateTime.now()),
        certified = existing?.certified ?? false,
        paperBillReceived = existing?.paperBillReceived ?? false,
        existingAttachments = existing?.attachments ?? const [],
        lines = existing == null || existing.lines.isEmpty
            ? [BillLineForm()]
            : [for (final l in existing.lines) BillLineForm(description: l.description, amount: l.amount)];

  final TextEditingController billNumber;
  final TextEditingController usage;
  final TextEditingController place;
  DateTime? billDate;
  bool certified;
  bool paperBillReceived;
  final List<BillLineForm> lines;
  final List<BillAttachment> existingAttachments;
  final List<AttachmentInput> newAttachments = [];

  final FocusNode billNumberFocus = FocusNode();
  final FocusNode billDateFocus = FocusNode();
  final FocusNode usageFocus = FocusNode();
  final FocusNode placeFocus = FocusNode();
  final FocusNode saveFocus = FocusNode();

  double get total => lines.fold(0, (s, l) => s + (l.amountValue ?? 0));

  BillLineForm addLine() {
    final line = BillLineForm();
    lines.add(line);
    return line;
  }

  void removeLine(BillLineForm line) {
    if (lines.length == 1) return;
    lines.remove(line);
    line.dispose();
  }

  SaveBillReq toRequest() => SaveBillReq(
        billNumber: billNumber.text,
        billDate: billDate,
        usage: usage.text,
        place: place.text,
        certified: certified,
        paperBillReceived: paperBillReceived,
        lines: [for (final l in lines) BillLineInput(l.description.text, l.amountValue)],
        attachments: List.of(newAttachments),
      );

  void dispose() {
    for (final c in [billNumber, usage, place]) {
      c.dispose();
    }
    for (final f in [billNumberFocus, billDateFocus, usageFocus, placeFocus, saveFocus]) {
      f.dispose();
    }
    for (final l in lines) {
      l.dispose();
    }
  }
}
