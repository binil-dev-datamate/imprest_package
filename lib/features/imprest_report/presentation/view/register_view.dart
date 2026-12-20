import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_report/data/entities/report_entities.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/components/report_date_filters.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/components/report_shell.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view_model/imprest_report_cubit.dart';
import 'package:imprest_cash/shared/components/report_summary_bar.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/shared/imprest/imprest_table.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/dropdown.dart';

/// Request register (IMP-12): every request with cash, bills, returns,
/// dues, closure and refill.
class RegisterView extends StatelessWidget {
  const RegisterView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => getIt<ImprestReportCubit>()..loadRegister(), child: const _RegisterBody());
}

class _RegisterBody extends StatefulWidget {
  const _RegisterBody();

  @override
  State<_RegisterBody> createState() => _RegisterBodyState();
}

class _RegisterBodyState extends State<_RegisterBody> {
  final _statusFocus = FocusNode();

  @override
  void dispose() {
    _statusFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestReportCubit>();
    return ImprestReportShell(
      title: 'Imprest Request Register',
      semanticsId: ImprestIds.reportRegister,
      onRetry: cubit.loadRegister,
      filters: [
        ReportDateFilters(from: cubit.from, to: cubit.to, onChanged: cubit.setRange),
        SizedBox(
          width: 190,
          child: CustomDropdown<RequestStatus?>(
            items: const [null, ...RequestStatus.filterable],
            value: cubit.status,
            focusNode: _statusFocus,
            itemLabel: (s) => s?.label ?? 'All statuses',
            onChanged: (s) => setState(() => cubit.status = s),
          ),
        ),
        withSemanticsId(ImprestIds.reportLoad, AppPrimaryButton(label: 'Show', onPressed: cubit.loadRegister)),
      ],
      content: (context, state) {
        if (state is! RegisterLoaded) return null;
        final r = state.register;
        String m(double v) => ImprestFormat.money(v, precision: r.decimalPrecision);
        return ImprestTable<RegisterRow>(
          rows: r.rows,
          onOpen: (x) => context.push(ImprestRoutes.requestDetail(x.requestId)),
          columns: [
            ImprestColumn('Number', (x) => Text(x.number)),
            ImprestColumn('Date', (x) => Text(ImprestFormat.date(x.requestDate))),
            ImprestColumn('Requested by', (x) => Text(x.requesterName)),
            ImprestColumn('Purpose', (x) => Text(x.purpose, overflow: TextOverflow.ellipsis), flex: 4),
            ImprestColumn('Status', (x) => ImprestStatusChip.request(x.status)),
            ImprestColumn('Issued', (x) => Text(m(x.amountIssued)), numeric: true),
            ImprestColumn('Bills', (x) => Text(m(x.verifiedBillsTotal)), numeric: true),
            ImprestColumn('Returned', (x) => Text(m(x.cashReturned)), numeric: true),
            ImprestColumn('Dues', (x) => Text(m(x.pendingDues)), numeric: true),
            ImprestColumn('Refill', (x) => Text(x.recoupNumber ?? '')),
          ],
        );
      },
      footer: (context, state) {
        if (state is! RegisterLoaded) return null;
        final r = state.register;
        String m(double v) => ImprestFormat.money(v, precision: r.decimalPrecision);
        return ReportSummaryBar(cells: [
          ReportSummaryCell(value: '${r.totalRequests} request(s)', flex: 2),
          ReportSummaryCell(value: 'Issued ${m(r.totalCashIssued)}', flex: 2),
          ReportSummaryCell(value: 'Bills ${m(r.totalVerifiedBills)}', flex: 2),
          ReportSummaryCell(value: 'Returned ${m(r.totalCashReturned)}', flex: 2),
          ReportSummaryCell(value: 'Dues ${m(r.totalPendingDues)}', flex: 2),
          ReportSummaryCell(value: 'Refilled ${m(r.totalRefilledBills)}', flex: 2),
          ReportSummaryCell(value: 'Not refilled ${m(r.totalUnrefilledBills)}', flex: 2, textAlign: TextAlign.end),
        ]);
      },
    );
  }
}
