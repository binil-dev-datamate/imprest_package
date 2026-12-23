import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/features/imprest_voucher/domain/repositories/imprest_voucher_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: ImprestVoucherRepository)
class ImprestVoucherRepositoryImpl implements ImprestVoucherRepository {
  ImprestVoucherRepositoryImpl(this._api);

  final ImprestApiClient _api;

  @override
  Future<Either<Failure, Uint8List>> voucherPdf(VoucherType type, int id) =>
      guardImprestCall(() => _api.getBytes(ImprestEndpoints.voucherPdf(type.wire, id), query: {'download': false}));

  @override
  Future<Either<Failure, Uint8List>> attachment(int billId, int attachmentId) =>
      guardImprestCall(() => _api.getBytes(ImprestEndpoints.billAttachment(billId, attachmentId), query: {'download': false}));
}
