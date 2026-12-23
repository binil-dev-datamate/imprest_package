import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/features/imprest_voucher/domain/usecases/imprest_voucher_usecases.dart';
import 'package:injectable/injectable.dart';

part 'imprest_voucher_state.dart';

/// Loads a voucher PDF or a bill attachment for viewing, printing and saving.
@injectable
class ImprestVoucherCubit extends Cubit<ImprestVoucherState> {
  ImprestVoucherCubit(this._usecases) : super(VoucherInitial());

  final ImprestVoucherUsecases _usecases;
  Uint8List? _bytes;

  Future<void> loadVoucher(VoucherType type, int id) => _load(() => _usecases.voucherPdf(type, id));

  Future<void> loadAttachment(int billId, int attachmentId) => _load(() => _usecases.attachment(billId, attachmentId));

  Future<void> _load(Future<Either<Failure, Uint8List>> Function() call) async {
    emit(VoucherLoading());
    final result = await call();
    result.fold((f) => emit(VoucherFailure(f)), (bytes) {
      _bytes = bytes;
      emit(VoucherLoaded(bytes, ImprestVoucherUsecases.isPdf(bytes)));
    });
  }

  Future<void> save(String fileName) async {
    final bytes = _bytes;
    if (bytes == null) return;
    final result = await _usecases.save(bytes, fileName);
    result.fold((f) => emit(VoucherSaveFailure(f)), (_) => emit(VoucherSaved(fileName)));
    emit(VoucherLoaded(bytes, ImprestVoucherUsecases.isPdf(bytes)));
  }
}
