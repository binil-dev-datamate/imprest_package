import 'package:dartz/dartz.dart';
import 'package:imprest_cash/core/errors/failure.dart';
import 'package:imprest_cash/core/errors/validation.dart';
import 'package:imprest_cash/core/errors/exceptions.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/report_export/export_report.dart';
import 'package:imprest_cash/core/report_export/report_exports.dart';
import 'package:imprest_cash/features/imprest_attention/data/entities/attention_item.dart';
import 'package:imprest_cash/features/imprest_attention/domain/repositories/imprest_attention_repository.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_report/data/entities/report_entities.dart';
import 'package:imprest_cash/features/imprest_report/data/model/api/audit_query.dart';
import 'package:imprest_cash/features/imprest_report/domain/repositories/imprest_report_repository.dart';
import 'package:injectable/injectable.dart';

@injectable
class ImprestReportUsecases with ReportExports {
  ImprestReportUsecases(this._repository, this._attention, this.reportExporter);

  final ImprestReportRepository _repository;
  final ImprestAttentionRepository _attention;

  @override
  final ReportExporter reportExporter;

  void _checkRange(DateTime? from, DateTime? to) {
    if (from != null && to != null && to.isBefore(from)) throw ValidationException('To date cannot be before from date.');
  }

  Future<Either<Failure, PoolStatement>> statement(int poolId, DateTime? from, DateTime? to) =>
      validateThen(() => _checkRange(from, to), () => _repository.statement(poolId, from: from, to: to));

  Future<Either<Failure, PoolRegister>> register(int poolId, {RequestStatus? status, DateTime? from, DateTime? to}) =>
      validateThen(() => _checkRange(from, to), () => _repository.register(poolId, status: status?.wire, from: from, to: to));

  /// Control checks (IMP-13). The backend has no controls endpoint, so they
  /// are built from the pool, the statement and the attention alerts.
  Future<Either<Failure, List<ControlCheck>>> controls(PoolDetail pool) async {
    final statement = await _repository.statement(pool.id);
    final attention = await _attention.summary();
    return statement.flatMap((s) => attention.map((a) => buildControlChecks(pool, s, a.items)));
  }

  static List<ControlCheck> buildControlChecks(PoolDetail pool, PoolStatement s, List<AttentionItem> alerts) {
    final b = pool.balance;
    final policy = pool.policy;
    String m(double v) => ImprestFormat.money(v, precision: s.decimalPrecision);
    ControlCheck check(String code, String title, bool ok, String okText, String failText,
            {AlertLevel failLevel = AlertLevel.warning, int? count, double? amount}) =>
        ControlCheck(code: code, title: title, level: ok ? AlertLevel.ok : failLevel, detail: ok ? okText : failText,
            count: ok ? null : count, amount: ok ? null : amount);
    AttentionItem? alert(AttentionType t) => alerts.where((i) => i.type == t).firstOrNull;
    final glDiff = s.imprestAdvanceGlBalance - s.fixedAmount;
    final overdue = alert(AttentionType.overdueAdvances);
    final lowLimit = b.fixedAmount * policy.lowBalanceAlertPercent / 100;
    return [
      check('INVARIANT', 'Pool parts add up to the fixed amount', s.invariantBalanced,
          'Cash in box, cash with people, dues and unrefilled bills equal ${m(s.fixedAmount)}.',
          'Cash in box, cash with people, dues and unrefilled bills do not equal ${m(s.fixedAmount)}.',
          failLevel: AlertLevel.failed),
      check('GL_MATCH', 'Advance account matches the pool', glDiff.abs() < 0.005,
          'Advance account balance is ${m(s.imprestAdvanceGlBalance)}.',
          'Advance account is ${m(s.imprestAdvanceGlBalance)} but the pool is ${m(s.fixedAmount)}. A manual journal may have been posted.',
          failLevel: AlertLevel.failed, amount: glDiff),
      check('LOW_CASH', 'Cash in box above ${policy.lowBalanceAlertPercent}%', b.cashInBox >= lowLimit,
          'Cash in box is ${m(b.cashInBox)}.', 'Cash in box is ${m(b.cashInBox)}, below ${m(lowLimit)}. Plan a refill.',
          amount: b.cashInBox),
      check('OVERDUE', 'Requests settled within ${policy.settlementDueDays} days', overdue == null || overdue.count == 0,
          'No issued cash is past the settlement period.', overdue?.message ?? '',
          failLevel: AlertLevel.critical, count: overdue?.count, amount: overdue?.amount),
      check('PENDING_DUES', 'No pending dues', b.pendingDues == 0, 'Nobody owes the pool.',
          '${b.pendingDuesRequestCount} request(s) owe ${m(b.pendingDues)}.',
          count: b.pendingDuesRequestCount, amount: b.pendingDues),
      check('UNSIGNED', 'Covering notes signed', b.unsignedClosedRequestCount == 0, 'Every closed request has a signed covering note.',
          '${b.unsignedClosedRequestCount} closed request(s) wait for a covering note.', count: b.unsignedClosedRequestCount),
      check('YEAR_END', 'Ready for year end', s.yearEndWarning == null, 'No year-end warning.', s.yearEndWarning ?? ''),
    ];
  }

  Future<Either<Failure, AuditPage>> audit(int poolId, AuditQuery query) => _repository.audit(poolId, query);

  ReportNumber _n(double v, int p) => ReportNumber(v, ImprestFormat.money(v, precision: p), decimals: p);

  ExportReport statementExport(PoolStatement s) => (
        title: 'Imprest Pool Statement - ${s.poolName}',
        filename: 'imprest_statement_${ImprestFormat.date(s.periodFrom)}_${ImprestFormat.date(s.periodTo)}',
        scope: 'Period ${ImprestFormat.date(s.periodFrom)} to ${ImprestFormat.date(s.periodTo)} · '
            'Opening ${ImprestFormat.money(s.openingCashInBox, precision: s.decimalPrecision)} · '
            'Closing ${ImprestFormat.money(s.closingCashInBox, precision: s.decimalPrecision)}',
        columns: const ['Date', 'Event', 'Reference', 'Journal', 'Description', 'Cash in', 'Cash out', 'Cash in box'],
        rows: [
          for (final e in s.entries)
            [
              ImprestFormat.date(e.date),
              e.eventType,
              e.referenceNumber,
              e.accountingVoucherNumber ?? '',
              e.description,
              _n(e.cashIn, s.decimalPrecision),
              _n(e.cashOut, s.decimalPrecision),
              _n(e.runningBoxBalance, s.decimalPrecision),
            ]
        ],
      );

  ExportReport registerExport(PoolRegister r) => (
        title: 'Imprest Request Register - ${r.poolName}',
        filename: 'imprest_register',
        scope: '${r.totalRequests} request(s)',
        columns: const ['Number', 'Date', 'Requested by', 'Department', 'Purpose', 'Status', 'Issued', 'Bills', 'Returned', 'Dues', 'Closure', 'Refill'],
        rows: [
          for (final x in r.rows)
            [
              x.number,
              ImprestFormat.date(x.requestDate),
              x.requesterName,
              x.departmentName,
              x.purpose,
              x.status.label,
              _n(x.amountIssued, r.decimalPrecision),
              _n(x.verifiedBillsTotal, r.decimalPrecision),
              _n(x.cashReturned, r.decimalPrecision),
              _n(x.pendingDues, r.decimalPrecision),
              x.closureNumber ?? '',
              x.recoupNumber ?? '',
            ]
        ],
      );
}
