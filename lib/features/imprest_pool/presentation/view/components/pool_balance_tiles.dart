import 'package:flutter/material.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/features/imprest_request/data/model/request_list_mode.dart';
import 'package:imprest_cash/shared/imprest/imprest_split_bar.dart';
import 'package:imprest_cash/shared/imprest/imprest_stat_tile.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Pool balance on the home screen:
/// - a header (caption, pool name, status, fixed amount);
/// - four icon tiles with their share of the fixed amount (4 across from
///   720 px, otherwise 2 x 2);
/// - a split bar of the fixed amount, or a "not funded yet" note for a Draft
///   pool;
/// - a mismatch warning (Active pools only);
/// - shortcut cards with counts that open the matching list.
///
/// [PoolBalanceCard] stays in use for the narrow side columns of Overview
/// and Controls.
class PoolBalanceTiles extends StatelessWidget {
  const PoolBalanceTiles({super.key, required this.pool, this.onOpen});

  final PoolDetail pool;

  /// Opens a route; links and shortcuts are only clickable when this is set.
  final void Function(String path)? onOpen;

  static const wideBreakpoint = 720.0;

  static const _withPeopleColor = AppColors.statusNoAction;
  static const _duesColor = AppColors.statusPending;
  static const _billsColor = AppColors.statusAccepted;

  @override
  Widget build(BuildContext context) {
    final b = pool.balance;
    final primary = Theme.of(context).colorScheme.primary;
    final isDraft = pool.status == PoolStatus.draft;
    String m(double v) => ImprestFormat.money(v, precision: pool.decimalPrecision);
    String? share(double v) =>
        isDraft || b.fixedAmount <= 0 ? null : '${(v / b.fixedAmount * 100).round()}% of fixed';
    VoidCallback? open(String path, bool allowed) => onOpen == null || !allowed ? null : () => onOpen!(path);

    final header = Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.end,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pool balance', style: TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
            const SizedBox(height: AppSpacing.xxs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(pool.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ImprestStatusChip.pool(pool.status),
              ],
            ),
          ],
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text('Fixed amount', style: TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
            const SizedBox(height: AppSpacing.xxs),
            Text(m(b.fixedAmount), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      ],
    );

    final tiles = [
      ImprestStatTile(
        label: 'Cash in box',
        value: m(b.cashInBox),
        icon: Icons.account_balance_wallet_outlined,
        tint: primary,
        caption: share(b.cashInBox),
        emphasis: true,
      ),
      ImprestStatTile(
        label: 'Cash with people',
        value: m(b.cashWithPeople),
        icon: Icons.groups_outlined,
        tint: _withPeopleColor,
        caption: share(b.cashWithPeople),
      ),
      ImprestStatTile(
        label: 'Pending dues',
        value: m(b.pendingDues),
        icon: Icons.schedule_outlined,
        tint: _duesColor,
        caption: share(b.pendingDues),
      ),
      ImprestStatTile(
        label: 'Bills not yet refilled',
        value: m(b.billsNotYetRefilled),
        icon: Icons.receipt_long_outlined,
        tint: _billsColor,
        caption: share(b.billsNotYetRefilled),
      ),
    ];

    final shortcuts = [
      ImprestShortcutCard(
        label: 'Open requests',
        count: b.openRequestCount,
        icon: Icons.description_outlined,
        onTap: RequestListMode.all.isAllowed
            ? open(ImprestRoutes.requestList(RequestListMode.all), true)
            : open(ImprestRoutes.requestList(RequestListMode.mine), ImprestPermissionManager.canCreateRequest),
      ),
      ImprestShortcutCard(
        label: 'Bills waiting',
        count: b.waitingBillCount,
        icon: Icons.receipt_outlined,
        onTap: open(ImprestRoutes.requestList(RequestListMode.billsToVerify), RequestListMode.billsToVerify.isAllowed),
      ),
      ImprestShortcutCard(
        label: 'Covering notes to sign',
        count: b.unsignedClosedRequestCount,
        icon: Icons.draw_outlined,
        onTap: open(ImprestRoutes.requestList(RequestListMode.coveringNotes), RequestListMode.coveringNotes.isAllowed),
      ),
      ImprestShortcutCard(
        label: 'Invoices ready to refill',
        count: b.unrefilledSignedInvoiceCount,
        icon: Icons.autorenew,
        onTap: open(ImprestRoutes.recoupNew, ImprestPermissionManager.canCreateRecoup),
      ),
    ];

    return LayoutBuilder(builder: (context, c) {
      final perRow = c.maxWidth >= wideBreakpoint ? 4 : 2;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: AppSpacing.lg),
          _grid(tiles, perRow),
          const SizedBox(height: AppSpacing.md),
          if (isDraft)
            _Notice(
              icon: Icons.info_outline,
              color: AppColors.statusNoAction,
              text: 'Not funded yet. Fund the pool from Overview to start issuing cash.',
              onTap: open(ImprestRoutes.pool, ImprestPermissionManager.canReadPool),
            )
          else ...[
            ImprestSplitBar(
              total: b.fixedAmount,
              segments: [
                SplitSegment(label: 'Cash in box', value: b.cashInBox, color: primary, display: m(b.cashInBox)),
                SplitSegment(
                    label: 'Cash with people', value: b.cashWithPeople, color: _withPeopleColor, display: m(b.cashWithPeople)),
                SplitSegment(label: 'Pending dues', value: b.pendingDues, color: _duesColor, display: m(b.pendingDues)),
                SplitSegment(
                    label: 'Bills not yet refilled',
                    value: b.billsNotYetRefilled,
                    color: _billsColor,
                    display: m(b.billsNotYetRefilled)),
              ],
            ),
            if (pool.status == PoolStatus.active && !b.isBalanced) ...[
              const SizedBox(height: AppSpacing.sm),
              _Notice(
                icon: Icons.error_outline,
                color: AppColors.statusRejected,
                text: 'Parts add up to '
                    '${m(b.cashInBox + b.cashWithPeople + b.pendingDues + b.billsNotYetRefilled)}, '
                    'not the fixed amount ${m(b.fixedAmount)}. See Controls.',
                onTap: open(ImprestRoutes.controls, ImprestPermissionManager.canReadReports),
              ),
            ],
          ],
          const SizedBox(height: AppSpacing.lg),
          _grid(shortcuts, perRow),
        ],
      );
    });
  }

  /// [perRow] children per row with 12 px gaps; rows share their tallest height.
  static Widget _grid(List<Widget> children, int perRow) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += perRow) {
      if (i > 0) rows.add(const SizedBox(height: AppSpacing.md));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var j = i; j < i + perRow && j < children.length; j++) ...[
              if (j > i) const SizedBox(width: AppSpacing.md),
              Expanded(child: children[j]),
            ],
          ],
        ),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}

/// A one-line note on a light tint of [color] (radius 8, padding 12 x 8);
/// clickable with a chevron when [onTap] is set.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.color, required this.text, this.onTap});

  final IconData icon;
  final Color color;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: color))),
            if (onTap != null) Icon(Icons.chevron_right, size: 16, color: color),
          ]),
        ),
      ),
    );
  }
}
