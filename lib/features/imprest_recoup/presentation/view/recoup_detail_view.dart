import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_recoup/data/entities/recoup_entities.dart';
import 'package:imprest_cash/features/imprest_recoup/presentation/view_model/imprest_recoup_cubit.dart';
import 'package:imprest_cash/shared/imprest/imprest_layout.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_input_dialog.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:imprest_cash/shared/widgets/key_value_meta_card.dart';
import 'package:imprest_cash/shared/widgets/read_only_summary_card.dart';

/// One refill: invoices included, the journal's expense lines, cancel (IMP-11).
class RecoupDetailView extends StatelessWidget {
  const RecoupDetailView({super.key, required this.recoupId});

  final int recoupId;

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => getIt<ImprestRecoupCubit>()..loadDetail(recoupId), child: _RecoupDetailBody(recoupId: recoupId));
}

class _RecoupDetailBody extends StatelessWidget {
  const _RecoupDetailBody({required this.recoupId});
  final int recoupId;

  Future<void> _cancel(BuildContext context, Recoup r) async {
    final result = await showImprestInputDialog(
      context,
      title: 'Cancel refill ${r.number}',
      message: 'Cancels journal ${r.accountingVoucherNumber ?? ''} and returns its ${r.includedRequestCount} invoice(s) to "ready to refill".',
      confirmLabel: 'Cancel refill',
      textLabel: 'Reason',
      textRequired: true,
      destructive: true,
    );
    if (result != null && context.mounted) await context.read<ImprestRecoupCubit>().cancel(result.text ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestRecoupCubit>();
    final theme = Theme.of(context);
    return ImprestPage(
      title: 'Refill',
      semanticsId: 'imprest.refill.detail',
      body: BlocConsumer<ImprestRecoupCubit, ImprestRecoupState>(
        listener: (context, state) {
          if (state is RecoupActionSuccess) showImprestSuccess(context, state.message);
          if (state is RecoupActionFailure) showImprestFailure(context, state.failure);
        },
        builder: (context, state) {
          if (state is RecoupLoadFailure) {
            return CustomErrorWidget(
                message: state.failure.message, errorType: state.failure.reason, onRetry: () => cubit.loadDetail(recoupId));
          }
          final r = cubit.detail;
          if (r == null) return const Center(child: CircularProgressIndicator());
          final busy = state is RecoupActionInProgress;
          String m(double v) => ImprestFormat.money(v);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text('${r.number} · ${r.type.label}', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
                  Text(m(r.amount), style: theme.textTheme.titleLarge),
                  const Gap(AppSpacing.md),
                  ImprestStatusChip.recoup(r.status),
                ]),
                ImprestGaps.titleToBody,
                Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
                  AppOutlinedButton(label: 'Refill voucher', onPressed: () => context.push(ImprestRoutes.voucher(VoucherType.recoup, r.id))),
                  if (r.status == RecoupStatus.posted && context.read<ImprestRecoupCubit>().canCancel)
                    withSemanticsId(
                      ImprestIds.recoupCancel,
                      AppOutlinedButton(label: 'Cancel refill', onPressed: busy ? null : () => _cancel(context, r)),
                    ),
                ]),
                ImprestGaps.section,
                const ImprestSectionTitle('Details'),
                ImprestGaps.titleToBody,
                KeyValueMetaCard(entries: [
                  MapEntry('Refill date', ImprestFormat.date(r.refillDate)),
                  MapEntry('Book', '${r.bookName} (${r.bookType.label})'),
                  MapEntry('Instrument', ImprestFormat.text(r.instrumentNumber)),
                  MapEntry('Accounting voucher', ImprestFormat.text(r.accountingVoucherNumber)),
                  MapEntry('Posted by', ImprestFormat.text(r.createdByName)),
                  MapEntry('Posted at', ImprestFormat.dateTime(r.postedAt)),
                  MapEntry('Remarks', ImprestFormat.text(r.remarks)),
                  if (r.status == RecoupStatus.cancelled) ...[
                    MapEntry('Cancelled by', ImprestFormat.text(r.cancelledByName)),
                    MapEntry('Cancelled at', ImprestFormat.dateTime(r.cancelledAt)),
                    MapEntry('Cancel reason', ImprestFormat.text(r.cancelReason)),
                  ],
                ]),
                ImprestGaps.section,
                ReadOnlySummaryCard(
                  title: 'Journal',
                  rows: [
                    for (final e in r.expenseSummary) SummaryRowData(label: 'Dr ${e.expenseAccountName}', value: m(e.amount)),
                    SummaryRowData(label: 'Cr ${r.bookName}', value: m(r.amount), bold: true, showDividerBefore: true),
                  ],
                ),
                ImprestGaps.section,
                ImprestSectionTitle('Invoices included (${r.includedRequests.length})', subtitle: 'Open one to see its bills.'),
                ImprestGaps.titleToBody,
                for (final i in r.includedRequests)
                  InkWell(
                    onTap: () => context.push(ImprestRoutes.requestDetail(i.requestId)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.sm),
                      child: Row(children: [
                        Expanded(flex: 2, child: Text(i.requestNumber)),
                        Expanded(flex: 2, child: Text(ImprestFormat.text(i.closureNumber))),
                        Expanded(flex: 3, child: Text(i.requesterName)),
                        Expanded(flex: 2, child: Text('Taken ${m(i.cashTaken)}', textAlign: TextAlign.right)),
                        Expanded(flex: 2, child: Text('Returned ${m(i.cashReturned)}', textAlign: TextAlign.right)),
                        Expanded(flex: 2, child: Text('Bills ${m(i.verifiedBillsTotal)}', textAlign: TextAlign.right)),
                      ]),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
