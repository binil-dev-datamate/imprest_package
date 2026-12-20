part of 'imprest_voucher_cubit.dart';

sealed class ImprestVoucherState {}

final class VoucherInitial extends ImprestVoucherState {}

class VoucherLoading extends ImprestVoucherState {}

class VoucherLoaded extends ImprestVoucherState {
  VoucherLoaded(this.bytes, this.isPdf);
  final Uint8List bytes;
  final bool isPdf;
}

class VoucherFailure extends ImprestVoucherState {
  VoucherFailure(this.failure);
  final Failure failure;
}

class VoucherSaved extends ImprestVoucherState {
  VoucherSaved(this.fileName);
  final String fileName;
}

class VoucherSaveFailure extends ImprestVoucherState {
  VoucherSaveFailure(this.failure);
  final Failure failure;
}
