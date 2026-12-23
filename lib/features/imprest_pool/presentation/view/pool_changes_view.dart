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
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view/components/pool_change_dialog.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view_model/imprest_pool_cubit.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_input_dialog.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/imprest/imprest_posting_dialog.dart';
import 'package:imprest_cash/shared/imprest/imprest_session.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/shared/imprest/imprest_table.dart';
import 'package:imprest_cash/shared/widgets/app_empty_state.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';

/// Pool changes (IMP-02): increase, decrease or close, with approval by
/// someone other than the requester (R1).
class PoolChangesView extends StatelessWidget {
  const PoolChangesView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ImprestPoolCubit>()..loadPoolAndChanges(),
      child: const _PoolChangesBody(),
    );
  }
}

class _PoolChangesBody extends StatefulWidget {
  const _PoolChangesBody();

  @override
  State<_PoolChangesBody> createState() => _PoolChangesBodyState();
}

class _PoolChangesBodyState extends State<_PoolChangesBody> {
  Future<void> _newChange(PoolDetail pool) async {
    final input = await showPoolChangeDialog(context, pool);
    if (input == null || !mounted) return;
    await context.read<ImprestPoolCubit>().requestChange(input.type, input.newAmount, input.reason);
  }

  Future<void> _approve(PoolDetail pool, PoolChange change) async {
    final cubit = context.read<ImprestPoolCubit>();
    if (pool.fundingBookType.needsInstrument) await cubit.loadLookups([LookupKind.instruments]);
    if (!mounted) return;
    final m = ImprestFormat.money(change.differenceAmount.abs(), precision: pool.decimalPrecision);
    final result = await showPostingDialog(
      context,
      title: 'Approve ${change.changeType.label.toLowerCase()}',
      message: change.differenceAmount >= 0
          ? 'Posts a journal paying $m from ${pool.fundingBookName} into the pool.'
          : 'Posts a journal returning $m from the pool to ${pool.fundingBookName}.',
      confirmLabel: 'Approve',
      bookType: pool.fundingBookType,
      instruments: [for (final i in cubit.lookup(LookupKind.instruments)) MapEntry(i.id, i.name)],
      dateLabel: 'Effective date',
      initial: InstrumentInputFromChange.of(change),
      showRemarks: false,
    );
    if (result == null) return;
    await cubit.approveChange(change, result.date, result.instrument);
  }

  Future<void> _reject(PoolChange change) async {
    final result = await showImprestInputDialog(
      context,
      title: 'Reject change',
      message: '${change.changeType.label} requested by ${change.requestedByName}.',
      confirmLabel: 'Reject',
      textLabel: 'Reason',
      textRequired: true,
      destructive: true,
    );
    if (result == null || !mounted) return;
    await context.read<ImprestPoolCubit>().rejectChange(change, result.text ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestPoolCubit>();
    return ImprestPage(
      title: 'Pool Changes',
      semanticsId: ImprestIds.poolChanges,
      body: BlocConsumer<ImprestPoolCubit, ImprestPoolState>(
        listener: (context, state) {
          if (state is PoolActionSuccess) showImprestSuccess(context, state.message);
          if (state is PoolActionFailure) showImprestFailure(context, state.failure);
          if (state is PoolLookupsFailure) showImprestFailure(context, state.failure);
        },
        buildWhen: (_, s) => s is PoolLoadStates || s is PoolChangesStates || s is PoolActionStates,
        builder: (context, state) {
          if (state is PoolLoadFailure) {
            return CustomErrorWidget(message: state.failure.message, errorType: state.failure.reason, onRetry: cubit.loadPool);
          }
          if (state is PoolChangesFailure) {
            return CustomErrorWidget(message: state.failure.message, errorType: state.failure.reason, onRetry: cubit.loadChanges);
          }
          if (state is PoolNotSetUp) {
            return const AppEmptyState(icon: Icons.account_balance_wallet_outlined, title: 'No Imprest pool for this branch');
          }
          final pool = cubit.pool;
          if (pool == null) return const Center(child: CircularProgressIndicator());
          final busy = state is PoolActionInProgress;
          final me = imprestCurrentUserId();
          final canRequest = ImprestPermissionManager.canRequestPoolChange && pool.isActive && pool.openChange == null;
          String m(double v) => ImprestFormat.money(v, precision: pool.decimalPrecision);

          return Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text('Fixed amount ${m(pool.fixedAmount)} · Cash in box ${m(pool.balance.cashInBox)}',
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
                  if (canRequest)
                    withSemanticsId(
                      ImprestIds.poolChangeNew,
                      AppPrimaryButton(label: 'Request change', icon: const Icon(Icons.add, size: 16), onPressed: busy ? null : () => _newChange(pool)),
                    ),
                ]),
                const Gap(AppSpacing.md),
                Expanded(
                  child: cubit.changes.isEmpty
                      ? const AppEmptyState(
                          icon: Icons.history,
                          title: 'No pool changes yet',
                          body: 'Increases, decreases and closing of the pool are listed here.')
                      : ImprestTable<PoolChange>(
                          rows: cubit.changes,
                          columns: [
                            ImprestColumn('Type', (c) => Text(c.changeType.label), flex: 1),
                            ImprestColumn('From', (c) => Text(m(c.oldAmount)), numeric: true),
                            ImprestColumn('To', (c) => Text(m(c.newAmount)), numeric: true),
                            ImprestColumn('Reason', (c) => Text(c.reason, overflow: TextOverflow.ellipsis), flex: 4),
                            ImprestColumn('Requested by', (c) => Text('${c.requestedByName}\n${ImprestFormat.date(c.requestedAt)}')),
                            ImprestColumn('Status', (c) => ImprestStatusChip.change(c.status)),
                            ImprestColumn('Voucher', (c) => Text(ImprestFormat.text(c.voucherNumber))),
                            ImprestColumn('Actions', flex: 3, (c) {
                              final canDecide =
                                  c.status == PoolChangeStatus.pending && ImprestPermissionManager.canApprovePoolChange;
                              if (canDecide && c.requestedBy == me) {
                                return const Text('Needs another approver', style: TextStyle(fontStyle: FontStyle.italic));
                              }
                              return Wrap(spacing: AppSpacing.xs, children: [
                                if (canDecide) ...[
                                  withSemanticsId(ImprestIds.poolChangeApprove(c.id),
                                      AppPrimaryButton(label: 'Approve', height: 30, onPressed: busy ? null : () => _approve(pool, c))),
                                  withSemanticsId(ImprestIds.poolChangeReject(c.id),
                                      AppOutlinedButton(label: 'Reject', height: 30, onPressed: busy ? null : () => _reject(c))),
                                ],
                                if (c.status == PoolChangeStatus.approved)
                                  AppOutlinedButton(
                                    label: 'Voucher',
                                    height: 30,
                                    onPressed: () => context.push(ImprestRoutes.voucher(VoucherType.change, c.id)),
                                  ),
                              ]);
                            }),
                          ],
                          rowId: (c) => 'imprest.pool.changes.row.${c.id}',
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
