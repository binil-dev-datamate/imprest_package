part of 'imprest_report_cubit.dart';

sealed class ImprestReportState {}

final class ReportInitial extends ImprestReportState {}

abstract class ReportLoadStates extends ImprestReportState {}

class ReportLoading extends ReportLoadStates {}

class StatementLoaded extends ReportLoadStates {
  StatementLoaded(this.statement);
  final PoolStatement statement;
}

class RegisterLoaded extends ReportLoadStates {
  RegisterLoaded(this.register);
  final PoolRegister register;
}

class ControlsLoaded extends ReportLoadStates {
  ControlsLoaded(this.checks, this.pool);
  final List<ControlCheck> checks;
  final PoolDetail pool;
}

class AuditLoaded extends ReportLoadStates {
  AuditLoaded(this.page);
  final AuditPage page;
}

class ReportFailure extends ReportLoadStates {
  ReportFailure(this.failure);
  final Failure failure;
}

abstract class ReportExportStates extends ImprestReportState {}

class ReportExported extends ReportExportStates {
  ReportExported(this.message);
  final String message;
}

class ReportPrintReady extends ReportExportStates {
  ReportPrintReady(this.bytes, this.title);
  final Uint8List bytes;
  final String title;
}

class ReportExportFailure extends ReportExportStates {
  ReportExportFailure(this.failure);
  final Failure failure;
}
