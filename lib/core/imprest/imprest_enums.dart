/// Exact status strings from the API contract (section 2). Unknown values
/// map to `unknown` so a new backend status never breaks a screen.
library;

enum PoolStatus {
  draft('Draft', 'Draft'),
  awaitingCustodianSignature('AwaitingCustodianSignature', 'Waiting for custodian'),
  active('Active', 'Active'),
  closed('Closed', 'Closed'),
  unknown('', 'Unknown');

  const PoolStatus(this.wire, this.label);
  final String wire;
  final String label;
}

enum PoolChangeType {
  increase('Increase'),
  decrease('Decrease'),
  close('Close'),
  unknown('');

  const PoolChangeType(this.wire);
  final String wire;
  String get label => wire.isEmpty ? 'Unknown' : wire;
}

enum PoolChangeStatus {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected'),
  unknown('');

  const PoolChangeStatus(this.wire);
  final String wire;
  String get label => wire.isEmpty ? 'Unknown' : wire;
}

enum RequestStatus {
  pending('Pending', 'Waiting for cash'),
  issued('Issued', 'Cash issued'),
  closed('Closed', 'Closed'),
  signed('Signed', 'Signed'),
  refilled('Refilled', 'Refilled'),
  cancelled('Cancelled', 'Cancelled'),
  unknown('', 'Unknown');

  const RequestStatus(this.wire, this.label);
  final String wire;
  final String label;

  static const filterable = [pending, issued, closed, signed, refilled, cancelled];
}

enum BillStatus {
  waiting('Waiting', 'Waiting'),
  accepted('Accepted', 'Accepted'),
  returned('Returned', 'Returned'),
  unknown('', 'Unknown');

  const BillStatus(this.wire, this.label);
  final String wire;
  final String label;

  bool get isEditable => this == waiting || this == returned;
}

enum RecoupType {
  regular('Regular'),
  emergency('Emergency'),
  unknown('');

  const RecoupType(this.wire);
  final String wire;
  String get label => wire.isEmpty ? 'Unknown' : wire;
}

enum RecoupStatus {
  posted('Posted'),
  cancelled('Cancelled'),
  unknown('');

  const RecoupStatus(this.wire);
  final String wire;
  String get label => wire.isEmpty ? 'Unknown' : wire;
}

enum BookType {
  cash('CASH', 'Cash'),
  bank('BANK', 'Bank'),
  unknown('', 'Unknown');

  const BookType(this.wire, this.label);
  final String wire;
  final String label;

  bool get needsInstrument => this == bank;
}

/// Path segment of `GET /vouchers/{type}/{id}/pdf`.
enum VoucherType {
  funding('funding', 'Funding voucher'),
  change('change', 'Pool change voucher'),
  cashIssue('cash-issue', 'Cash issue voucher'),
  invoice('invoice', 'Invoice and covering note'),
  recoup('recoup', 'Refill voucher');

  const VoucherType(this.wire, this.label);
  final String wire;
  final String label;
}

/// Severity of a control check or attention item (proposed O8 shapes).
enum AlertLevel {
  ok('Ok'),
  info('Info'),
  action('Action'),
  warning('Warning'),
  critical('Critical'),
  failed('Failed');

  const AlertLevel(this.wire);
  final String wire;
}
