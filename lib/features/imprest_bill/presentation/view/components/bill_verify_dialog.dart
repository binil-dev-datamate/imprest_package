import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_bill/data/entities/bill_entities.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/shared/imprest/imprest_input_dialog.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/dropdown.dart';
import 'package:imprest_cash/shared/wrappers/escape_pop_wrapper_v2.dart';

class BillVerifyDecision {
  const BillVerifyDecision.accept(this.defaultAccountId, this.lineAccounts) : returnReason = null;
  const BillVerifyDecision.returnBill(this.returnReason)
      : defaultAccountId = null,
        lineAccounts = const {};

  final int? defaultAccountId;
  final Map<int, int> lineAccounts;
  final String? returnReason;
}

/// Accept a bill (choose the expense account for each line) or return it
/// with a reason.
Future<BillVerifyDecision?> showBillVerifyDialog(BuildContext context, {required Bill bill, required List<LookupItem> accounts}) {
  return showDialog<BillVerifyDecision>(context: context, builder: (_) => _BillVerifyDialog(bill: bill, accounts: accounts));
}

class _BillVerifyDialog extends StatefulWidget {
  const _BillVerifyDialog({required this.bill, required this.accounts});
  final Bill bill;
  final List<LookupItem> accounts;

  @override
  State<_BillVerifyDialog> createState() => _BillVerifyDialogState();
}

class _BillVerifyDialogState extends State<_BillVerifyDialog> {
  late final Map<int, int?> _lineAccount = {
    for (final l in widget.bill.lines) l.id: l.expenseAccountId ?? (widget.accounts.length == 1 ? widget.accounts.first.id : null),
  };
  late final Map<int, FocusNode> _focus = {for (final l in widget.bill.lines) l.id: FocusNode()};

  @override
  void dispose() {
    for (final f in _focus.values) {
      f.dispose();
    }
    super.dispose();
  }

  void _applyToAll(int? id) => setState(() => _lineAccount.updateAll((_, __) => id));

  Future<void> _return() async {
    final result = await showImprestInputDialog(
      context,
      title: 'Return bill',
      message: 'Tell ${widget.bill.billNumber}\'s owner what to fix.',
      confirmLabel: 'Return bill',
      textLabel: 'Reason',
      textRequired: true,
      destructive: true,
    );
    if (result != null && mounted) Navigator.of(context).pop(BillVerifyDecision.returnBill(result.text ?? ''));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ids = widget.accounts.map((a) => a.id).toList();
    String label(int? id) => id == null ? 'Choose account' : widget.accounts.firstWhere((a) => a.id == id).display;
    final complete = _lineAccount.values.every((v) => v != null);
    return EscapePoppableWrapperV2(
      child: AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Check bill ${widget.bill.billNumber}', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${widget.bill.usage} · ${ImprestFormat.date(widget.bill.billDate)} · ${ImprestFormat.money(widget.bill.total)}'),
                const Gap(AppSpacing.md),
                Row(children: [
                  const Expanded(child: Text('Use one account for all lines')),
                  SizedBox(
                    width: 280,
                    child: CustomDropdown<int?>(
                      items: [null, ...ids],
                      value: null,
                      itemLabel: (id) => id == null ? 'Choose' : label(id),
                      dropdownWidth: 280,
                      onChanged: _applyToAll,
                    ),
                  ),
                ]),
                const Divider(),
                for (final l in widget.bill.lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Row(children: [
                      Expanded(child: Text('${l.slNo}. ${l.description}')),
                      SizedBox(width: 110, child: Text(ImprestFormat.money(l.amount), textAlign: TextAlign.right)),
                      const Gap(AppSpacing.md),
                      SizedBox(
                        width: 280,
                        child: CustomDropdown<int>(
                          items: ids,
                          value: _lineAccount[l.id],
                          focusNode: _focus[l.id],
                          itemLabel: label,
                          dropdownWidth: 280,
                          hint: 'Choose account',
                          onChanged: (id) => setState(() => _lineAccount[l.id] = id),
                        ),
                      ),
                    ]),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          AppOutlinedButton(label: 'Cancel', onPressed: () => Navigator.of(context).pop()),
          withSemanticsId(ImprestIds.billVerifyReturn, AppOutlinedButton(label: 'Return', onPressed: _return)),
          withSemanticsId(
            ImprestIds.billVerifyAccept,
            AppPrimaryButton(
              label: 'Accept',
              onPressed: complete
                  ? () => Navigator.of(context).pop(BillVerifyDecision.accept(null, {for (final e in _lineAccount.entries) e.key: e.value!}))
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
