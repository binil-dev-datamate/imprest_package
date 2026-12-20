import 'package:flutter/material.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/imprest/instrument_input.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/shared/imprest/imprest_input_dialog.dart';
import 'package:imprest_cash/shared/widgets/dropdown.dart';
import 'package:imprest_cash/shared/widgets/form_row.dart';

class PoolChangeInput {
  const PoolChangeInput(this.type, this.newAmount, this.reason);
  final PoolChangeType type;
  final double? newAmount;
  final String reason;
}

/// Asks for the change type, the new fixed amount (not for Close) and the reason.
Future<PoolChangeInput?> showPoolChangeDialog(BuildContext context, PoolDetail pool) async {
  var type = PoolChangeType.increase;
  final picked = await showDialog<PoolChangeType>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('What change do you need?'),
      children: [
        for (final t in const [PoolChangeType.increase, PoolChangeType.decrease, PoolChangeType.close])
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(t),
            child: Text(switch (t) {
              PoolChangeType.increase => 'Increase the fixed amount',
              PoolChangeType.decrease => 'Decrease the fixed amount',
              _ => pool.balance.canClose ? 'Close the pool' : 'Close the pool (not possible yet: cash or invoices are open)',
            }),
          ),
      ],
    ),
  );
  if (picked == null || !context.mounted) return null;
  type = picked;
  final current = ImprestFormat.money(pool.fixedAmount, precision: pool.decimalPrecision);
  final result = await showImprestInputDialog(
    context,
    title: '${type.label} pool',
    message: type == PoolChangeType.close
        ? 'Closing returns all cash in the box to ${pool.fundingBookName}. Someone else must approve it.'
        : 'Current fixed amount is $current. Someone else must approve the change.',
    confirmLabel: 'Send for approval',
    amountLabel: type == PoolChangeType.close ? null : 'New fixed amount',
    textLabel: 'Reason',
    textRequired: true,
    extra: FormColumnWidget(
      label: 'Change',
      child: CustomDropdown<PoolChangeType>(items: [type], value: type, itemLabel: (t) => t.label, onChanged: (_) {}),
    ),
  );
  if (result == null) return null;
  return PoolChangeInput(type, result.amount, result.text ?? '');
}

/// Pre-fills the approval dialog with the instrument entered on the request.
abstract final class InstrumentInputFromChange {
  static InstrumentInput of(PoolChange c) =>
      InstrumentInput(instrumentId: c.instrumentId, instrumentNumber: c.instrumentNumber, instrumentDate: c.instrumentDate);
}
