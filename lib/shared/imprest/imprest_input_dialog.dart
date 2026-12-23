import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_dialog_title.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/form_row.dart';
import 'package:imprest_cash/shared/widgets/textfield.dart';
import 'package:imprest_cash/shared/wrappers/escape_pop_wrapper_v2.dart';
import 'package:imprest_cash/theme/colors.dart';

class ImprestDialogResult {
  const ImprestDialogResult({this.amount, this.text});
  final double? amount;
  final String? text;
}

/// Confirmation dialog with an optional amount and an optional text field
/// (remarks or reason). The Cubit validates what comes back; the dialog only
/// keeps the confirm button disabled while a required field is empty.
Future<ImprestDialogResult?> showImprestInputDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? amountLabel,
  double? initialAmount,
  String? textLabel,
  bool textRequired = false,
  Widget? extra,
  bool destructive = false,
}) {
  return showDialog<ImprestDialogResult>(
    context: context,
    builder: (_) => _ImprestInputDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      amountLabel: amountLabel,
      initialAmount: initialAmount,
      textLabel: textLabel,
      textRequired: textRequired,
      extra: extra,
      destructive: destructive,
    ),
  );
}

class _ImprestInputDialog extends StatefulWidget {
  const _ImprestInputDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.amountLabel,
    this.initialAmount,
    this.textLabel,
    this.textRequired = false,
    this.extra,
    this.destructive = false,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String? amountLabel;
  final double? initialAmount;
  final String? textLabel;
  final bool textRequired;
  final Widget? extra;
  final bool destructive;

  @override
  State<_ImprestInputDialog> createState() => _ImprestInputDialogState();
}

class _ImprestInputDialogState extends State<_ImprestInputDialog> {
  late final TextEditingController _amount =
      TextEditingController(text: widget.initialAmount == null ? '' : widget.initialAmount!.toStringAsFixed(2));
  final TextEditingController _text = TextEditingController();
  final FocusNode _amountFocus = FocusNode();
  final FocusNode _textFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _amount.addListener(_refresh);
    _text.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _amount.dispose();
    _text.dispose();
    _amountFocus.dispose();
    _textFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  bool get _canConfirm =>
      (widget.amountLabel == null || parseAmount(_amount.text) != null) &&
      (!widget.textRequired || _text.text.trim().isNotEmpty);

  void _confirm() {
    if (!_canConfirm) return;
    Navigator.of(context).pop(ImprestDialogResult(
      amount: widget.amountLabel == null ? null : parseAmount(_amount.text),
      text: _text.text.trim().isEmpty ? null : _text.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return EscapePoppableWrapperV2(
      child: AlertDialog(
        backgroundColor: Colors.white,
        titlePadding: ImprestDialogTitle.titlePadding,
        contentPadding: ImprestDialogTitle.contentPadding,
        actionsPadding: ImprestDialogTitle.actionsPadding,
        title: ImprestDialogTitle(widget.title),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.message, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textGreyColor)),
              if (widget.extra != null) ...[const Gap(AppSpacing.md), widget.extra!],
              if (widget.amountLabel != null)
                FormColumnWidget(
                  label: widget.amountLabel!,
                  isRequired: true,
                  child: withSemanticsId(
                    ImprestIds.dialogAmount,
                    CustomTextField(
                      controller: _amount,
                      focusNode: _amountFocus,
                      autoFocus: true,
                      textAlign: TextAlign.right,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: amountInputFormatters(),
                      onFieldSubmitted: (_) => (widget.textLabel != null ? _textFocus : _confirmFocus).requestFocus(),
                    ),
                  ),
                ),
              if (widget.textLabel != null)
                FormColumnWidget(
                  label: widget.textLabel!,
                  isRequired: widget.textRequired,
                  child: withSemanticsId(
                    ImprestIds.dialogRemarks,
                    CustomTextField(
                      controller: _text,
                      focusNode: _textFocus,
                      autoFocus: widget.amountLabel == null,
                      maxLines: 2,
                      onFieldSubmitted: (_) => _confirm(),
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          withSemanticsId(
            ImprestIds.dialogCancel,
            AppOutlinedButton(label: 'Cancel', onPressed: () => Navigator.of(context).pop()),
          ),
          withSemanticsId(
            ImprestIds.dialogConfirm,
            AppPrimaryButton(
              label: widget.confirmLabel,
              focusNode: _confirmFocus,
              autofocus: widget.amountLabel == null && widget.textLabel == null,
              backgroundColor: widget.destructive ? AppColors.statusRejected : null,
              onPressed: _canConfirm ? _confirm : null,
            ),
          ),
        ],
      ),
    );
  }
}
