import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_report/data/entities/report_entities.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/components/report_date_filters.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/components/report_shell.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view_model/imprest_report_cubit.dart';
import 'package:imprest_cash/shared/components/report_summary_bar.dart';
import 'package:imprest_cash/shared/imprest/imprest_table.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Pool statement (IMP-12): every cash movement in the box with a running
/// balance, plus the reconciliation to the advance account.
class StatementView extends StatelessWidget {
  const StatementView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => getIt<ImprestReportCubit>()..loadStatement(), child: const _StatementBody());
}

class _StatementBody extends StatelessWidget {
  const _StatementBody();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestReportCubit>();
    final now = DateTime.now();
    return ImprestReportShell(
      title: 'Imprest Pool Statement',
      semanticsId: ImprestIds.reportStatement,
      onRetry: cubit.loadStatement,
      filters: [
        ReportDateFilters(
          from: cubit.from ?? DateTime(now.year, now.month, 1),
          to: cubit.to ?? DateUtils.dateOnly(now),
          onChanged: cubit.setRange,
        ),
        withSemanticsId(ImprestIds.reportLoad, AppPrimaryButton(label: 'Show', onPressed: cubit.loadStatement)),
      ],
      content: (context, state) {
        if (state is! StatementLoaded) return null;
        final s = state.statement;
        String m(double v) => ImprestFormat.money(v, precision: s.decimalPrecision);
        return Column(children: [
          if (!s.invariantBalanced)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              color: AppColors.statusRejected.withValues(alpha: 0.08),
              child: Text(
                'Advance account balance ${m(s.imprestAdvanceGlBalance)} does not match the pool fixed amount ${m(s.fixedAmount)}. '
                'See the Controls report.',
                style: const TextStyle(color: AppColors.statusRejected),
              ),
            ),
          if (s.yearEndWarning != null)
            Padding(padding: const EdgeInsets.all(8), child: Text(s.yearEndWarning!, style: const TextStyle(color: AppColors.statusPending))),
          Expanded(
            child: ImprestTable<StatementEntry>(
              rows: s.entries,
              columns: [
                ImprestColumn('Date', (e) => Text(ImprestFormat.date(e.date))),
                ImprestColumn('Event', (e) => Text(e.eventType)),
                ImprestColumn('Reference', (e) => Text(e.referenceNumber)),
                ImprestColumn('Journal', (e) => Text(e.accountingVoucherNumber ?? '')),
                ImprestColumn('Description', (e) => Text(e.description, overflow: TextOverflow.ellipsis), flex: 5),
                ImprestColumn('Cash in', (e) => Text(e.cashIn == 0 ? '' : m(e.cashIn)), numeric: true),
                ImprestColumn('Cash out', (e) => Text(e.cashOut == 0 ? '' : m(e.cashOut)), numeric: true),
                ImprestColumn('Cash in box', (e) => Text(m(e.runningBoxBalance)), numeric: true),
              ],
            ),
          ),
        ]);
      },
      footer: (context, state) {
        if (state is! StatementLoaded) return null;
        final s = state.statement;
        String m(double v) => ImprestFormat.money(v, precision: s.decimalPrecision);
        return Column(children: [
          ReportSummaryBar(cells: [
            ReportSummaryCell(value: 'Opening ${m(s.openingCashInBox)}', flex: 2),
            ReportSummaryCell(value: 'Funding ${m(s.fundingAndIncreases)}', flex: 2),
            ReportSummaryCell(value: 'Issued ${m(s.cashIssued)}', flex: 2),
            ReportSummaryCell(value: 'Returned ${m(s.cashReturned)}', flex: 2),
            ReportSummaryCell(value: 'Refills ${m(s.refillsPosted)}', flex: 2),
            ReportSummaryCell(value: 'Closing ${m(s.closingCashInBox)}', flex: 2, textAlign: TextAlign.end),
          ]),
          ReportSummaryBar(cells: [
            ReportSummaryCell(value: 'Fixed ${m(s.fixedAmount)}', flex: 2),
            ReportSummaryCell(value: 'In box now ${m(s.currentCashInBox)}', flex: 2),
            ReportSummaryCell(value: 'With people ${m(s.cashWithPeople)}', flex: 2),
            ReportSummaryCell(value: 'Dues ${m(s.pendingDues)}', flex: 2),
            ReportSummaryCell(value: 'Not refilled ${m(s.billsNotYetRefilled)}', flex: 2),
            ReportSummaryCell(value: 'Advance account ${m(s.imprestAdvanceGlBalance)}', flex: 2, textAlign: TextAlign.end),
          ]),
        ]);
      },
    );
  }
}
