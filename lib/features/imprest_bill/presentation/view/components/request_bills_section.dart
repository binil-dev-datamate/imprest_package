import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_bill/data/entities/bill_entities.dart';
import 'package:imprest_cash/features/imprest_bill/presentation/view/components/bill_verify_dialog.dart';
import 'package:imprest_cash/features/imprest_bill/presentation/view_model/imprest_bill_cubit.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/shared/imprest/imprest_attachment_link.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_layout.dart';
import 'package:imprest_cash/shared/imprest/imprest_session.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:imprest_cash/theme/colors.dart';
import 'package:imprest_cash/utils/dialogs/delete_confirmation_dialog.dart';

/// Bills on a request, with edit/delete for the owner and checking for
/// a bill checker (not the owner, R1). Needs an [ImprestBillCubit] above it.
class RequestBillsSection extends StatelessWidget {
  const RequestBillsSection({super.key, required this.request});

  final RequestDetail request;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestBillCubit>();
    return BlocConsumer<ImprestBillCubit, ImprestBillState>(
      listener: (context, state) {
        if (state is BillActionSuccess) showImprestSuccess(context, state.message);
        if (state is BillActionFailure) showImprestFailure(context, state.failure);
      },
      builder: (context, state) {
        if (state is BillListFailure) {
          return CustomErrorWidget(
              message: state.failure.message, errorType: state.failure.reason, onRetry: () => cubit.loadBills(request.id));
        }
        if (state is BillListLoading || state is BillInitial) return const LinearProgressIndicator();
        final bills = cubit.bills;
        final busy = state is BillActionInProgress;
        final accepted = cubit.acceptedTotal;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ImprestSectionTitle(
              'Bills (${bills.length})',
              subtitle: 'Each bill is checked before the request can be closed.',
              trailing: ImprestLabelValue('Accepted', '${ImprestFormat.money(accepted)} of ${ImprestFormat.money(request.amount)}',
                  emphasis: true, alignEnd: true),
            ),
            ImprestGaps.titleToBody,
            if (bills.isEmpty)
              ImprestInfoNote(
                  request.status == RequestStatus.issued ? 'No bills yet. The person who took the cash adds bills here.' : 'No bills.')
            else
              for (final b in bills) _BillCard(bill: b, request: request, busy: busy),
          ],
        );
      },
    );
  }
}

class _BillCard extends StatelessWidget {
  const _BillCard({required this.bill, required this.request, required this.busy});

  final Bill bill;
  final RequestDetail request;
  final bool busy;

  Future<void> _check(BuildContext context) async {
    final cubit = context.read<ImprestBillCubit>();
    await cubit.loadAccounts();
    if (!context.mounted) return;
    final decision = await showBillVerifyDialog(context, bill: bill, accounts: cubit.accounts);
    if (decision == null) return;
    if (decision.returnReason != null) {
      await cubit.returnBill(bill, decision.returnReason!);
    } else {
      await cubit.accept(bill, defaultAccountId: decision.defaultAccountId, lineAccounts: decision.lineAccounts);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDeleteConfirmationDialog(context, 'Delete bill ${bill.billNumber}?', mode: DeleteDialogMode.delete);
    if ((ok?.confirmed ?? false) && context.mounted) await context.read<ImprestBillCubit>().delete(bill);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final me = imprestCurrentUserId();
    final isOwner = request.requesterUserId == me;
    final canEdit = isOwner && request.status == RequestStatus.issued && bill.status.isEditable;
    final canCheck = !isOwner && ImprestPermissionManager.canVerifyBills && bill.status == BillStatus.waiting;

    return withSemanticsId(
      ImprestIds.billRow(bill.id),
      Card(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        shape: RoundedRectangleBorder(side: const BorderSide(color: AppColors.borderColorGrey), borderRadius: BorderRadius.circular(6)),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text('${bill.billNumber} · ${ImprestFormat.date(bill.billDate)} · ${bill.usage}',
                      style: theme.textTheme.titleSmall),
                ),
                Text(ImprestFormat.money(bill.total), style: theme.textTheme.titleSmall),
                const Gap(AppSpacing.sm),
                ImprestStatusChip.bill(bill.status),
              ]),
              if (bill.status == BillStatus.returned && bill.returnReason != null) ...[
                const Gap(AppSpacing.sm),
                ImprestInfoNote('Returned: ${bill.returnReason}', tone: ImprestNoteTone.error),
              ],
              if (bill.verifiedByName != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text('Checked by ${bill.verifiedByName} on ${ImprestFormat.dateTime(bill.verifiedAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textGreyColor)),
                ),
              const Gap(AppSpacing.sm),
              for (final l in bill.lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    SizedBox(width: 28, child: Text('${l.slNo}.')),
                    Expanded(flex: 4, child: Text(l.description)),
                    Expanded(flex: 3, child: Text(l.expenseAccountName ?? '', style: theme.textTheme.bodySmall)),
                    SizedBox(width: 120, child: Text(ImprestFormat.money(l.amount), textAlign: TextAlign.right)),
                  ]),
                ),
              const Gap(AppSpacing.sm),
              Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
                for (final a in bill.attachments)
                  Tooltip(
                    message: 'Open ${a.fileName}',
                    child: ImprestAttachmentLink(
                      icon: a.isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
                      label: a.fileName,
                      onOpen: () => context.push(ImprestRoutes.attachment(bill.id, a.id), extra: a.fileName),
                    ),
                  ),
                if (bill.paperBillReceived) const ImprestCheckNote('Paper bill received'),
                if (canEdit) ...[
                  AppOutlinedButton(
                    label: 'Edit',
                    height: 32,
                    onPressed: busy
                        ? null
                        : () async {
                            final saved = await context.push<bool>(ImprestRoutes.billEdit(request.id, earliest: request.issuedDate ?? request.requestDate), extra: bill);
                            if (saved == true && context.mounted) context.read<ImprestBillCubit>().loadBills(request.id);
                          },
                  ),
                  AppOutlinedButton(label: 'Delete', height: 32, onPressed: busy ? null : () => _delete(context)),
                ],
                if (canCheck)
                  AppPrimaryButton(label: 'Check bill', height: 32, onPressed: busy ? null : () => _check(context)),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
