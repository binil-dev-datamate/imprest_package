import 'package:flutter/material.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/shared/widgets/read_only_summary_card.dart';

/// Where the pool's fixed amount is right now. The four parts always add
/// up to the fixed amount; a mismatch is flagged.
class PoolBalanceCard extends StatelessWidget {
  const PoolBalanceCard({super.key, required this.pool, this.title = 'Pool balance'});

  final PoolDetail pool;
  final String title;

  @override
  Widget build(BuildContext context) {
    final b = pool.balance;
    String m(double v) => ImprestFormat.money(v, precision: pool.decimalPrecision);
    return withSemanticsId(
      ImprestIds.homeBalance,
      ReadOnlySummaryCard(
        title: title,
        rows: [
          SummaryRowData(label: 'Cash in box', value: m(b.cashInBox), bold: true),
          SummaryRowData(label: 'Cash with people', value: m(b.cashWithPeople)),
          SummaryRowData(label: 'Pending dues', value: m(b.pendingDues)),
          SummaryRowData(label: 'Bills not yet refilled', value: m(b.billsNotYetRefilled)),
          SummaryRowData(label: 'Fixed amount', value: m(b.fixedAmount), bold: true, showDividerBefore: true),
          // A Draft pool is not funded yet, so its parts are zero by design.
          if (pool.isActive && !b.isBalanced) const SummaryRowData(label: 'Check', value: 'Parts do not add up - see Controls'),
          SummaryRowData(label: 'Open requests', value: '${b.openRequestCount}', showDividerBefore: true),
          SummaryRowData(label: 'Bills waiting', value: '${b.waitingBillCount}'),
          SummaryRowData(label: 'Covering notes to sign', value: '${b.unsignedClosedRequestCount}'),
          SummaryRowData(label: 'Invoices ready to refill', value: '${b.unrefilledSignedInvoiceCount}'),
        ],
      ),
    );
  }
}
