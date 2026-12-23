import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/imprest/instrument_input.dart';
import 'package:imprest_cash/features/imprest_pool/data/entities/pool_entities.dart';
import 'package:imprest_cash/shared/imprest/imprest_input_dialog.dart';
import 'package:imprest_cash/shared/imprest/imprest_dialog_title.dart';
import 'package:imprest_cash/shared/wrappers/escape_pop_wrapper_v2.dart';
import 'package:imprest_cash/theme/colors.dart';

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
    builder: (ctx) => EscapePoppableWrapperV2(
      child: AlertDialog(
        backgroundColor: Colors.white,
        titlePadding: ImprestDialogTitle.titlePadding,
        contentPadding: ImprestDialogTitle.actionsPadding,
        title: const ImprestDialogTitle('What change do you need?'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ChangeOption(
                icon: Icons.trending_up,
                title: 'Increase the fixed amount',
                subtitle: 'More cash from ${pool.fundingBookName} into the pool.',
                onTap: () => Navigator.of(ctx).pop(PoolChangeType.increase),
              ),
              const Gap(AppSpacing.sm),
              _ChangeOption(
                icon: Icons.trending_down,
                title: 'Decrease the fixed amount',
                subtitle: 'Return part of the cash in the box to ${pool.fundingBookName}.',
                onTap: () => Navigator.of(ctx).pop(PoolChangeType.decrease),
              ),
              const Gap(AppSpacing.sm),
              _ChangeOption(
                icon: Icons.lock_outline,
                title: 'Close the pool',
                subtitle: pool.balance.canClose
                    ? 'Return all cash to ${pool.fundingBookName} and close the pool.'
                    : 'Not possible yet: requests, bills, dues or invoices are still open.',
                onTap: pool.balance.canClose ? () => Navigator.of(ctx).pop(PoolChangeType.close) : null,
              ),
            ],
          ),
        ),
      ),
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
  );
  if (result == null) return null;
  return PoolChangeInput(type, result.amount, result.text ?? '');
}

/// Pre-fills the approval dialog with the instrument entered on the request.
abstract final class InstrumentInputFromChange {
  static InstrumentInput of(PoolChange c) =>
      InstrumentInput(instrumentId: c.instrumentId, instrumentNumber: c.instrumentNumber, instrumentDate: c.instrumentDate);
}

/// One choice in the change picker: icon, 13 w600 title, 12 px grey line.
/// Disabled (grey, not clickable) when [onTap] is null.
class _ChangeOption extends StatelessWidget {
  const _ChangeOption({required this.icon, required this.title, required this.subtitle, this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final enabled = onTap != null;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.borderColorGrey),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: primary.withValues(alpha: 0.04),
        focusColor: primary.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(children: [
            Icon(icon, size: 20, color: enabled ? primary : AppColors.textGreyColor),
            const Gap(AppSpacing.md),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: enabled ? null : AppColors.textGreyColor)),
                const Gap(AppSpacing.xxs),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
              ]),
            ),
            if (enabled) const Icon(Icons.chevron_right, size: 18, color: AppColors.textGreyColor),
          ]),
        ),
      ),
    );
  }
}
