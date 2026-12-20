import 'package:imprest_cash/core/report_export/export_report.dart';

/// The CSV text, with the scope line (when present) above the header so the file states what it covers.
String encodeReportCsv(ExportReport report) => [
  if (report.scope case final text?) <Object>[text],
  report.columns,
  ...report.rows,
].map((row) => row.map(encodeCsvCell).join(',')).join('\r\n');

/// Numbers are written raw so spreadsheets read them as numbers; only text is quoted and formula-guarded.
String encodeCsvCell(Object cell) => switch (cell) {
  ReportNumber(:final value) => _plainNumber(value),
  num value => value.toString(),
  _ => escapeCsvText(cell.toString()),
};

String escapeCsvText(String value) {
  final trimmed = value.trimLeft();
  final formula = trimmed.isNotEmpty && '=+-@'.contains(trimmed[0]);
  return '"${formula ? "'" : ''}${value.replaceAll('"', '""')}"';
}

String _plainNumber(num value) => value is double && value.isFinite && value == value.truncateToDouble()
    ? value.toInt().toString()
    : value.toString();
