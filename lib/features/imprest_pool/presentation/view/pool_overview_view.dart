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
import 'package:imprest_cash/features/imprest_pool/data/model/api/pool_requests.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view/components/pool_balance_card.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view_model/imprest_pool_cubit.dart';
import 'package:imprest_cash/shared/components/adaptive_layout.dart';
import 'package:imprest_cash/shared/components/responsive_form_card.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_input_dialog.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/imprest/imprest_posting_dialog.dart';
import 'package:imprest_cash/shared/imprest/imprest_session.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/shared/widgets/app_empty_state.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:imprest_cash/shared/widgets/key_value_meta_card.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Pool overview: balance, setup details, funding and custodian signature.
class PoolOverviewView extends StatelessWidget {
  const PoolOverviewView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ImprestPoolCubit>()..loadPool(),
      child: const _PoolOverviewBody(),
    );
  }
}

class _PoolOverviewBody extends StatelessWidget {
  const _PoolOverviewBody();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestPoolCubit>();
    return ImprestPage(
      title: 'Imprest Pool',
      semanticsId: ImprestIds.poolOverview,
      body: BlocConsumer<ImprestPoolCubit, ImprestPoolState>(
        listenWhen: (_, s) => s is PoolActionSuccess || s is PoolActionFailure || s is PoolLookupsFailure,
        listener: (context, state) {
          if (state is PoolActionSuccess) showImprestSuccess(context, state.message);
          if (state is PoolActionFailure) showImprestFailure(context, state.failure);
          if (state is PoolLookupsFailure) showImprestFailure(context, state.failure);
        },
        buildWhen: (_, s) => s is PoolLoadStates || s is PoolActionStates,
        builder: (context, state) {
          if (state is PoolLoadFailure) {
            return CustomErrorWidget(message: state.failure.message, errorType: state.failure.reason, onRetry: cubit.loadPool);
          }
          if (state is PoolNotSetUp) {
            return AppEmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No Imprest pool for this branch',
              body: ImprestPermissionManager.canCreatePool
                  ? 'Set up the pool: fixed amount, custodian, books and the expense accounts it may pay.'
                  : 'Ask Finance to set up the Imprest pool for this branch.',
              action: ImprestPermissionManager.canCreatePool
                  ? AppPrimaryButton(
                      label: 'Set up pool',
                      onPressed: () async {
                        final created = await context.push<bool>(ImprestRoutes.poolSetup);
                        if (created == true) cubit.loadPool();
                      },
                    )
                  : null,
            );
          }
          final pool = cubit.pool;
          if (pool == null) return const Center(child: CircularProgressIndicator());
          return _PoolContent(pool: pool, busy: state is PoolActionInProgress || state is PoolLoading);
        },
      ),
    );
  }
}

class _PoolContent extends StatelessWidget {
  const _PoolContent({required this.pool, required this.busy});

  final PoolDetail pool;
  final bool busy;

  String _m(double v) => ImprestFormat.money(v, precision: pool.decimalPrecision);

  Future<void> _fund(BuildContext context) async {
    final cubit = context.read<ImprestPoolCubit>();
    if (pool.fundingBookType.needsInstrument) await cubit.loadLookups([LookupKind.instruments]);
    if (!context.mounted) return;
    final result = await showPostingDialog(
      context,
      title: 'Fund the pool',
      message: 'Moves ${_m(pool.fixedAmount)} from ${pool.fundingBookName} into the pool. '
          '${pool.custodianName} then signs for the cash and the pool becomes active.',
      entries: [
        PostingEntry(debit: true, account: pool.advanceAccountName, amount: _m(pool.fixedAmount)),
        PostingEntry(debit: false, account: pool.fundingBookName, amount: _m(pool.fixedAmount)),
      ],
      confirmLabel: 'Fund pool',
      bookType: pool.fundingBookType,
      instruments: [for (final i in cubit.lookup(LookupKind.instruments)) MapEntry(i.id, i.name)],
      dateLabel: 'Funding date',
    );
    if (result == null) return;
    await cubit.fundPool(FundPoolReq(fundingDate: result.date, instrument: result.instrument, remarks: result.remarks));
  }

  Future<void> _sign(BuildContext context) async {
    final result = await showImprestInputDialog(
      context,
      title: 'Sign for the cash',
      message: 'Confirm that you received ${_m(pool.fixedAmount)} in cash for ${pool.name}.',
      confirmLabel: 'Sign',
      textLabel: 'Remarks',
    );
    if (result == null || !context.mounted) return;
    await context.read<ImprestPoolCubit>().signFunding(result.text);
  }

  @override
  Widget build(BuildContext context) {
    final isCustodian = imprestCurrentUserId() == pool.custodianUserId;
    final canFund = pool.status == PoolStatus.draft && ImprestPermissionManager.canCreatePool;
    final canSign = pool.status == PoolStatus.awaitingCustodianSignature && isCustodian;

    // Main step at the bottom, like the other Imprest forms. Pool changes and
    // the spending policy are opened from the home menu; the funding voucher
    // sits under the status chip, top right.
    final actions = [
      if (canFund)
        withSemanticsId(ImprestIds.poolFund, AppPrimaryButton(label: 'Fund pool', onPressed: busy ? null : () => _fund(context))),
      if (canSign)
        withSemanticsId(ImprestIds.poolSign, AppPrimaryButton(label: 'Sign for cash', onPressed: busy ? null : () => _sign(context))),
    ];

    final details = KeyValueMetaCard(entries: [
      MapEntry('Custodian', pool.custodianName),
      MapEntry('Advance account', pool.advanceAccountName),
      MapEntry('Funding book', '${pool.fundingBookName} (${pool.fundingBookType.label})'),
      MapEntry('Refill book', '${pool.refillBookName} (${pool.refillBookType.label})'),
      MapEntry('Funding voucher', ImprestFormat.text(pool.fundingVoucherNumber)),
      MapEntry('Accounting voucher', ImprestFormat.text(pool.fundingAccountingVoucherNumber)),
      MapEntry('Funded on', ImprestFormat.date(pool.fundingDate)),
      MapEntry('Custodian signed', ImprestFormat.dateTime(pool.custodianSignedAt)),
      MapEntry('Per-expense limit', _m(pool.policy.perExpenseLimit)),
      MapEntry('Default person limit', _m(pool.policy.defaultPersonLimit)),
    ]);

    final accounts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Expense accounts this pool may pay', style: Theme.of(context).textTheme.titleSmall),
        const Gap(AppSpacing.sm),
        // A plain read-only list: 13 px per account, inactive ones in grey.
        for (final a in pool.allowedAccounts)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            child: Text(
              a.isActive ? a.display : '${a.display} (inactive)',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: a.isActive ? null : AppColors.textGreyColor),
            ),
          ),
      ],
    );

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(pool.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            ImprestStatusChip.pool(pool.status),
            if (pool.fundingVoucherNumber != null) ...[
              const Gap(AppSpacing.sm),
              withSemanticsId(
                ImprestIds.poolFundingVoucher,
                AppOutlinedButton(
                  label: 'Funding voucher',
                  height: 32,
                  toolTip: 'Open funding voucher ${pool.fundingVoucherNumber}',
                  onPressed: () => context.push(ImprestRoutes.voucher(VoucherType.funding, pool.id)),
                ),
              ),
            ],
          ],
        ),
      ],
    );

    final notices = [
      if (pool.status == PoolStatus.draft)
        _Notice(canFund
            ? 'This pool is not funded yet. Fund it to post the journal; ${pool.custodianName} then signs for the cash and the pool becomes active.'
            : 'This pool is not funded yet. Someone with permission to create pools must fund it; ${pool.custodianName} then signs for the cash.'),
      if (pool.status == PoolStatus.awaitingCustodianSignature)
        _Notice(isCustodian
            ? 'The pool is funded. Sign to confirm you received the cash; the pool becomes active after your signature.'
            : 'Waiting for ${pool.custodianName} to sign for the cash.'),
      if (pool.balance.yearEndWarning != null) _Notice(pool.balance.yearEndWarning!),
      if (pool.openChange != null)
        _Notice('${pool.openChange!.changeType.label} to ${_m(pool.openChange!.newAmount)} is waiting for approval.'),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          const Gap(AppSpacing.md),
          for (final n in notices) ...[n, const Gap(AppSpacing.sm)],
          const Gap(AppSpacing.sm),
          AdaptiveLayout.split(
            compact: (_) => Column(children: [PoolBalanceCard(pool: pool), const Gap(AppSpacing.lg), details, const Gap(AppSpacing.lg), accounts]),
            regular: (_) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 360, child: PoolBalanceCard(pool: pool)),
                const Gap(AppSpacing.xl),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [details, const Gap(AppSpacing.lg), accounts])),
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const Gap(AppSpacing.xl),
            ResponsiveFormActionBar(actions: actions),
          ],
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.statusPending.withValues(alpha: 0.08),
          border: Border.all(color: AppColors.statusPending.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.statusPending),
          const Gap(AppSpacing.sm),
          Expanded(child: Text(text)),
        ]),
      );
}
