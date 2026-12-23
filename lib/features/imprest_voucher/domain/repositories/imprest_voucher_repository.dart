import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';

abstract class ImprestVoucherRepository {
  Future<Either<Failure, Uint8List>> voucherPdf(VoucherType type, int id);
  Future<Either<Failure, Uint8List>> attachment(int billId, int attachmentId);
}
