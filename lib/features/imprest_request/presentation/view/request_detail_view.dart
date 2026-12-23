import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_bill/presentation/view/components/request_bills_section.dart';
import 'package:imprest_cash/features/imprest_bill/presentation/view_model/imprest_bill_cubit.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/features/imprest_request/presentation/view_model/imprest_request_cubit.dart';
import 'package:imprest_cash/shared/imprest/imprest_layout.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_input_dialog.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/imprest/imprest_session.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:imprest_cash/shared/widgets/key_value_meta_card.dart';
import 'package:imprest_cash/theme/colors.dart';

/// One request and everything that happens to it (IMP-04 to IMP-09):
/// cash issue, signed voucher, bills, closure, dues and covering note.
class RequestDetailView extends StatelessWidget {
  const RequestDetailView({super.key, required this.requestId});

  final int requestId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<ImprestRequestCubit>()..loadDetail(requestId)),
        BlocProvider(create: (_) => getIt<ImprestBillCubit>()..loadBills(requestId)),
      ],
      child: _RequestDetailBody(requestId: requestId),
    );
  }
}

class _RequestDetailBody extends StatelessWidget {
  const _RequestDetailBody({required this.requestId});
  final int requestId;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestRequestCubit>();
    return ImprestPage(
      title: 'Imprest Request',
      semanticsId: ImprestIds.requestDetail,
      body: BlocConsumer<ImprestRequestCubit, ImprestRequestState>(
        listener: (context, state) {
          if (state is RequestActionSuccess) showImprestSuccess(context, state.message);
          if (state is RequestActionFailure) showImprestFailure(context, state.failure);
        },
        buildWhen: (_, s) => s is RequestDetailStates || s is RequestActionStates,
        builder: (context, state) {
          if (state is RequestDetailFailure) {
            return CustomErrorWidget(
                message: state.failure.message, errorType: state.failure.reason, onRetry: () => cubit.loadDetail(requestId));
          }
          final r = cubit.detail;
          if (r == null) return const Center(child: CircularProgressIndicator());
          return _RequestContent(request: r, busy: state is RequestActionInProgress);
        },
      ),
    );
  }
}

class _RequestContent extends StatelessWidget {
  const _RequestContent({required this.request, required this.busy});

  final RequestDetail request;
  final bool busy;

  String _m(double v) => ImprestFormat.money(v);

  Future<void> _ask(
    BuildContext context, {
    required String title,
    required String message,
    required String confirm,
    String? amountLabel,
    double? initialAmount,
    String textLabel = 'Remarks',
    bool textRequired = false,
    bool destructive = false,
    required Future<void> Function(ImprestDialogResult r) onConfirm,
  }) async {
    final result = await showImprestInputDialog(
      context,
      title: title,
      message: message,
      confirmLabel: confirm,
      amountLabel: amountLabel,
      initialAmount: initialAmount,
      textLabel: textLabel,
      textRequired: textRequired,
      destructive: destructive,
    );
    if (result != null) await onConfirm(result);
  }

  List<Widget> _actions(BuildContext context) {
    final cubit = context.read<ImprestRequestCubit>();
    final bills = context.read<ImprestBillCubit>();
    final r = request;
    final me = imprestCurrentUserId();
    final isOwner = r.requesterUserId == me;
    final actions = <Widget>[];

    Widget button(String id, String label, VoidCallback onPressed, {bool primary = true}) => withSemanticsId(
          ImprestIds.requestAction(id),
          primary
              ? AppPrimaryButton(label: label, onPressed: busy ? null : onPressed)
              : AppOutlinedButton(label: label, onPressed: busy ? null : onPressed),
        );

    switch (r.status) {
      case RequestStatus.pending:
        if (ImprestPermissionManager.canHandleCash && !isOwner) {
          actions.add(button('issue', 'Issue cash', () => _ask(context,
              title: 'Issue cash',
              message: 'Hand ${_m(r.amount)} to ${r.requesterName} and print the cash issue voucher for signature.',
              confirm: 'Issue cash',
              onConfirm: (d) => cubit.issue(d.text))));
        }
        if (isOwner) {
          actions.add(button('cancel', 'Cancel request', primary: false, () => _ask(context,
              title: 'Cancel request',
              message: 'Cancel ${r.number}? No cash has been issued.',
              confirm: 'Cancel request',
              textLabel: 'Reason',
              destructive: true,
              onConfirm: (d) => cubit.cancel(d.text))));
        }
      case RequestStatus.issued:
        if (ImprestPermissionManager.canHandleCash && r.receivedSignedAt == null) {
          actions.add(button('receipt', 'Record signed voucher', () => _ask(context,
              title: 'Record signed voucher',
              message: 'Confirm that ${r.requesterName} signed cash issue voucher ${r.voucherNumber}.',
              confirm: 'Record',
              onConfirm: (d) => cubit.recordReceipt(d.text))));
        }
        if (isOwner && ImprestPermissionManager.canCreateRequest) {
          actions.add(button('add-bill', 'Add bill', () async {
            final saved = await context.push<bool>(ImprestRoutes.billNew(r.id, earliest: r.issuedDate ?? r.requestDate));
            if (saved == true && context.mounted) bills.loadBills(r.id);
          }));
          actions.add(button('close', 'Close request', primary: false, () {
            final accepted = bills.acceptedTotal;
            final expected = (r.amount - accepted).clamp(0, r.amount).toDouble();
            _ask(context,
                title: 'Close request',
                message: 'Cash taken ${_m(r.amount)}, accepted bills ${_m(accepted)}. Return the unused cash '
                    '(${_m(expected)}). Anything not returned becomes pending dues. All bills must be checked first.',
                confirm: 'Close request',
                amountLabel: 'Cash returned',
                initialAmount: expected,
                onConfirm: (d) => cubit.closeRequest(accepted, d.amount, d.text));
          }));
        }
      case RequestStatus.closed:
        if (r.hasDues && ImprestPermissionManager.canHandleCash && !isOwner) {
          actions.add(button('settle-dues', 'Record dues paid', () => _ask(context,
              title: 'Record dues paid',
              message: '${r.requesterName} owes ${_m(r.pendingDues)}.',
              confirm: 'Record payment',
              amountLabel: 'Amount paid',
              initialAmount: r.pendingDues,
              onConfirm: (d) => cubit.settleDues(d.amount, d.text))));
        }
        if (!r.hasDues && ImprestPermissionManager.canSignCoveringNote && !isOwner) {
          actions.add(button('covering-note', 'Sign covering note', () => _ask(context,
              title: 'Sign covering note',
              message: 'Confirm the invoice and covering note for ${r.closureNumber} are correct. It then goes for refill.',
              confirm: 'Sign',
              onConfirm: (d) => cubit.signCoveringNote(d.text))));
        }
      case RequestStatus.signed:
      case RequestStatus.refilled:
      case RequestStatus.cancelled:
      case RequestStatus.unknown:
        break;
    }

    if (r.voucherNumber != null) {
      actions.add(button('cash-voucher', 'Cash issue voucher', primary: false,
          () => context.push(ImprestRoutes.voucher(VoucherType.cashIssue, r.id))));
    }
    if (r.closureNumber != null) {
      actions.add(button('invoice', 'Invoice and covering note', primary: false,
          () => context.push(ImprestRoutes.voucher(VoucherType.invoice, r.id))));
    }
    if (r.recoupId != null && ImprestPermissionManager.canReadRecoups) {
      actions.add(button('refill', 'Open refill', primary: false, () => context.push(ImprestRoutes.recoupDetail(r.recoupId!))));
    }
    return actions;
  }

  String? _note() {
    final r = request;
    final me = imprestCurrentUserId();
    final isOwner = r.requesterUserId == me;
    if (isOwner && r.status == RequestStatus.pending && ImprestPermissionManager.canHandleCash) {
      return 'This is your own request, so someone else must issue the cash.';
    }
    if (isOwner && r.status == RequestStatus.closed && !r.hasDues && ImprestPermissionManager.canSignCoveringNote) {
      return 'This is your own request, so someone else must sign the covering note.';
    }
    if (isOwner && r.status == RequestStatus.closed && r.hasDues && ImprestPermissionManager.canHandleCash) {
      return 'This is your own request, so someone else must record the dues you pay (${_m(r.pendingDues)}).';
    }
    if (r.status == RequestStatus.closed && r.hasDues) {
      return '${_m(r.pendingDues)} is still due from ${r.requesterName}. The covering note can be signed once it is paid.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final r = request;
    final theme = Theme.of(context);
    final note = _note();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('${r.number} · ${r.requesterName}', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            ),
            Text(_m(r.amount), style: theme.textTheme.titleLarge),
            const Gap(AppSpacing.md),
            ImprestStatusChip.request(r.status),
          ]),
          const Gap(AppSpacing.xs),
          Text(r.purpose, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textGreyColor)),
          if (note != null) ...[
            ImprestGaps.titleToBody,
            ImprestInfoNote(note, tone: ImprestNoteTone.warning),
          ],
          ImprestGaps.titleToBody,
          Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: _actions(context)),
          ImprestGaps.section,
          const ImprestSectionTitle('Details'),
          ImprestGaps.titleToBody,
          KeyValueMetaCard(entries: [
            MapEntry('Department', r.departmentName),
            MapEntry('Place', ImprestFormat.text(r.place)),
            MapEntry('Requested on', ImprestFormat.date(r.requestDate)),
            MapEntry('Issued by', ImprestFormat.text(r.issuedByName)),
            MapEntry('Issued on', ImprestFormat.date(r.issuedDate)),
            MapEntry('Cash issue voucher', ImprestFormat.text(r.voucherNumber)),
            MapEntry('Signed voucher received', ImprestFormat.dateTime(r.receivedSignedAt)),
            MapEntry('Closure number', ImprestFormat.text(r.closureNumber)),
            MapEntry('Cash returned', _m(r.cashReturned)),
            MapEntry('Pending dues', _m(r.pendingDues)),
            MapEntry('Covering note signed by', ImprestFormat.text(r.signedByName)),
            MapEntry('Signed on', ImprestFormat.dateTime(r.signedAt)),
            if (r.status == RequestStatus.cancelled) MapEntry('Cancel reason', ImprestFormat.text(r.cancelReason)),
          ]),
          ImprestGaps.section,
          RequestBillsSection(request: r),
        ],
      ),
    );
  }
}
