import 'dart:math' as math;
import 'dart:typed_data';

/// A loaded report ready to export; [scope] is the line stating what it covers.
typedef ExportReport = ({String title, String filename, String? scope, List<String> columns, List<List<Object>> rows});

/// A number cell: the CSV gets [value] as a plain number, the PDF prints [text] as the screen shows it.
final class ReportNumber {
  final num value;
  final String text;

  const ReportNumber._(this.value, this.text);

  /// Rounds [value] to [decimals] places so the CSV carries the shown precision, not float noise.
  factory ReportNumber(num value, String text, {required int decimals}) {
    final scale = math.pow(10, decimals);
    return ReportNumber._((value * scale).round() / scale, text);
  }

  @override
  String toString() => text;

  @override
  bool operator ==(Object other) => other is ReportNumber && other.value == value && other.text == text;

  @override
  int get hashCode => Object.hash(value, text);
}

abstract interface class ReportExporter {
  /// Saves the report as `<filename>.csv`; false when the user or platform did not save it.
  Future<bool> saveCsv(ExportReport report);

  Future<Uint8List> pdf(ExportReport report);
}
