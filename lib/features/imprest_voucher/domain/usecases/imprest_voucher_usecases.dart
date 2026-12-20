import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/api_error_type.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_voucher/domain/repositories/imprest_voucher_repository.dart';
import 'package:imprest_cash/utils/file_saver/file_save_service.dart';
import 'package:imprest_cash/utils/file_saver/pdf_save_service.dart';
import 'package:injectable/injectable.dart';

@injectable
class ImprestVoucherUsecases {
  ImprestVoucherUsecases(this._repository);

  final ImprestVoucherRepository _repository;

  Future<Either<Failure, Uint8List>> voucherPdf(VoucherType type, int id) => _repository.voucherPdf(type, id);

  Future<Either<Failure, Uint8List>> attachment(int billId, int attachmentId) => _repository.attachment(billId, attachmentId);

  /// True for PDF bytes (magic number `%PDF`).
  static bool isPdf(Uint8List bytes) =>
      bytes.length > 4 && bytes[0] == 0x25 && bytes[1] == 0x50 && bytes[2] == 0x44 && bytes[3] == 0x46;

  Future<Either<Failure, void>> save(Uint8List bytes, String fileName) async {
    try {
      final saved = isPdf(bytes) ? await PdfSaveService().savePdf(bytes, fileName) : await FileSaveService().saveFile(bytes, fileName);
      return saved ? const Right(null) : Left(Failure('The file was not saved.', ApiErrorType.unknown));
    } on Exception catch (e) {
      return Left(Failure('Could not save the file. $e', ApiErrorType.unknown));
    }
  }
}
