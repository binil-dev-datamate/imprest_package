import 'dart:typed_data';

import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/api_error_type.dart';
import 'package:imprest_cash/core/report_export/export_report.dart';
import 'package:dartz/dartz.dart';

/// CSV save and PDF build for a feature's use cases, with the failure messages the screens show.
mixin ReportExports {
  ReportExporter get reportExporter;

  Future<Either<Failure, void>> exportCsv(ExportReport report) async {
    try {
      if (await reportExporter.saveCsv(report)) return const Right(null);
      return Left(Failure('The CSV was not saved.', ApiErrorType.unknown));
    } on Exception catch (error) {
      return Left(Failure('Could not save the CSV. $error', ApiErrorType.unknown));
    }
  }

  Future<Either<Failure, Uint8List>> printDocument(ExportReport report) async {
    try {
      return Right(await reportExporter.pdf(report));
    } on Exception catch (error) {
      return Left(Failure('Could not print the report. $error', ApiErrorType.unknown));
    }
  }
}
