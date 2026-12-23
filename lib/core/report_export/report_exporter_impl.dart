import 'dart:convert';

import 'package:imprest_cash/core/report_export/report_csv.dart';
import 'package:imprest_cash/core/report_export/export_report.dart';
import 'package:imprest_cash/utils/file_saver/csv_save_service.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

@LazySingleton(as: ReportExporter)
class ReportExporterImpl implements ReportExporter {
  @override
  Future<bool> saveCsv(ExportReport report) =>
      CSVSaveService().saveCsv(utf8.encode(encodeReportCsv(report)), '${report.filename}.csv');

  /// A4 landscape, title and optional scope line above an 8pt table.
  @override
  Future<Uint8List> pdf(ExportReport report) async {
    final font = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        maxPages: 1000,
        theme: pw.ThemeData.withFont(base: font),
        header: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 8),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(report.title, style: const pw.TextStyle(fontSize: 16)),
              if (report.scope case final text?) pw.Text(text),
            ],
          ),
        ),
        build: (_) => [
          pw.TableHelper.fromTextArray(
            headers: report.columns,
            data: [
              for (final row in report.rows) [for (final cell in row) '$cell'],
            ],
            cellStyle: const pw.TextStyle(fontSize: 8),
            headerStyle: const pw.TextStyle(fontSize: 8),
          ),
        ],
      ),
    );
    return document.save();
  }
}
