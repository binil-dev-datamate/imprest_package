import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/report_export/export_report.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/usecases/imprest_lookup_usecases.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_pool/domain/usecases/imprest_pool_usecases.dart';
import 'package:imprest_cash/features/imprest_report/data/entities/report_entities.dart';
import 'package:imprest_cash/features/imprest_report/data/model/api/audit_query.dart';
import 'package:imprest_cash/features/imprest_report/domain/usecases/imprest_report_usecases.dart';
import 'package:injectable/injectable.dart';

part 'imprest_report_state.dart';

/// Pool statement, request register, controls and audit trail (IMP-12/13).
@injectable
class ImprestReportCubit extends Cubit<ImprestReportState> {
  ImprestReportCubit(this._usecases, this._poolUsecases, this._lookups) : super(ReportInitial());

  final ImprestReportUsecases _usecases;
  final ImprestLookupUsecases _lookups;
  final ImprestPoolUsecases _poolUsecases;

  PoolDetail? _pool;
  PoolDetail? get pool => _pool;

  DateTime? from;
  DateTime? to;
  RequestStatus? status;
  // Audit filters. People come from the branch users lookup.
  AuditEntityType? auditEntityType;
  int? auditActorId;
  int auditPage = 1;
  int auditLimit = 50;
  List<LookupItem> auditPeople = const [];

  ExportReport? _export;

  Future<int?> _poolId() async {
    if (_pool != null) return _pool!.id;
    final result = await _poolUsecases.getCurrentPool();
    return result.fold((f) {
      emit(ReportFailure(f));
      return null;
    }, (p) {
      _pool = p;
      return p.id;
    });
  }

  void setRange(DateTime? from, DateTime? to) {
    this.from = from;
    this.to = to;
  }

  Future<void> loadStatement() async {
    emit(ReportLoading());
    final poolId = await _poolId();
    if (poolId == null) return;
    final now = DateTime.now();
    from ??= DateTime(now.year, now.month, 1);
    to ??= DateTime(now.year, now.month, now.day);
    final result = await _usecases.statement(poolId, from, to);
    result.fold((f) => emit(ReportFailure(f)), (s) {
      _export = _usecases.statementExport(s);
      emit(StatementLoaded(s));
    });
  }

  Future<void> loadRegister() async {
    emit(ReportLoading());
    final poolId = await _poolId();
    if (poolId == null) return;
    final result = await _usecases.register(poolId, status: status, from: from, to: to);
    result.fold((f) => emit(ReportFailure(f)), (r) {
      _export = _usecases.registerExport(r);
      emit(RegisterLoaded(r));
    });
  }

  Future<void> loadControls() async {
    emit(ReportLoading());
    final poolId = await _poolId();
    if (poolId == null) return;
    final result = await _usecases.controls(_pool!);
    result.fold((f) => emit(ReportFailure(f)), (c) => emit(ControlsLoaded(c, _pool!)));
  }

  Future<void> loadAudit({int? page, int? limit}) async {
    auditPage = page ?? 1;
    if (limit != null) auditLimit = limit;
    emit(ReportLoading());
    final poolId = await _poolId();
    if (poolId == null) return;
    if (auditPeople.isEmpty) {
      final people = await _lookups.fetch(LookupKind.users);
      auditPeople = people.getOrElse(() => const []);
    }
    final query = AuditQuery(
        page: auditPage, limit: auditLimit, entityType: auditEntityType, actorUserId: auditActorId, from: from, to: to);
    final result = await _usecases.audit(poolId, query);
    result.fold((f) => emit(ReportFailure(f)), (a) => emit(AuditLoaded(a)));
  }


  Future<void> exportCsv() async {
    final report = _export;
    if (report == null) return;
    final previous = state;
    final result = await _usecases.exportCsv(report);
    result.fold((f) => emit(ReportExportFailure(f)), (_) => emit(ReportExported('Saved ${report.filename}.csv')));
    emit(previous);
  }

  Future<void> print() async {
    final report = _export;
    if (report == null) return;
    final previous = state;
    final result = await _usecases.printDocument(report);
    result.fold((f) => emit(ReportExportFailure(f)), (bytes) => emit(ReportPrintReady(bytes, report.title)));
    emit(previous);
  }
}
