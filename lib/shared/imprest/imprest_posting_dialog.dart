import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/instrument_input.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/shared/imprest/imprest_dialog_title.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_date_input.dart';
import 'package:imprest_cash/shared/widgets/dropdown.dart';
import 'package:imprest_cash/shared/widgets/form_row.dart';
import 'package:imprest_cash/shared/widgets/textfield.dart';
import 'package:imprest_cash/shared/wrappers/escape_pop_wrapper_v2.dart';
import 'package:imprest_cash/theme/colors.dart';

class PostingDialogResult {
  const PostingDialogResult({this.date, required this.instrument, this.remarks});
  final DateTime? date;
  final InstrumentInput instrument;
  final String? remarks;
}

/// One line of the journal preview: debit or credit, account name, amount.
class PostingEntry {
  const PostingEntry({required this.debit, required this.account, required this.amount});
  final bool debit;
  final String account;

  /// Already formatted with the company precision.
  final String amount;
}

/// Dialog for writes that post a journal (funding, pool change approval):
/// the voucher date, bank instrument fields when the book is BANK, and remarks.
Future<PostingDialogResult?> showPostingDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required BookType bookType,
  required List<MapEntry<int, String>> instruments,
  String dateLabel = 'Date',
  DateTime? firstDate,
  InstrumentInput initial = const InstrumentInput(),
  bool showRemarks = true,
  List<PostingEntry> entries = const [],
}) {
  return showDialog<PostingDialogResult>(
    context: context,
    builder: (_) => _PostingDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      bookType: bookType,
      instruments: instruments,
      dateLabel: dateLabel,
      firstDate: firstDate,
      initial: initial,
      showRemarks: showRemarks,
      entries: entries,
    ),
  );
}

class _PostingDialog extends StatefulWidget {
  const _PostingDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.bookType,
    required this.instruments,
    required this.dateLabel,
    required this.initial,
    required this.showRemarks,
    required this.entries,
    this.firstDate,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final BookType bookType;
  final List<MapEntry<int, String>> instruments;
  final String dateLabel;
  final DateTime? firstDate;
  final InstrumentInput initial;
  final bool showRemarks;
  final List<PostingEntry> entries;

  @override
  State<_PostingDialog> createState() => _PostingDialogState();
}

class _PostingDialogState extends State<_PostingDialog> {
  DateTime? _date = DateUtils.dateOnly(DateTime.now());
  late int? _instrumentId = widget.initial.instrumentId;
  late DateTime? _instrumentDate = widget.initial.instrumentDate ?? DateUtils.dateOnly(DateTime.now());
  late final TextEditingController _number = TextEditingController(text: widget.initial.instrumentNumber ?? '');
  final TextEditingController _remarks = TextEditingController();
  final FocusNode _dateFocus = FocusNode();
  final FocusNode _instrumentFocus = FocusNode();
  final FocusNode _numberFocus = FocusNode();
  final FocusNode _instrumentDateFocus = FocusNode();
  final FocusNode _remarksFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Keyboard-first: start on the date.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _dateFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    for (final n in [_dateFocus, _instrumentFocus, _numberFocus, _instrumentDateFocus, _remarksFocus, _confirmFocus]) {
      n.dispose();
    }
    _number.dispose();
    _remarks.dispose();
    super.dispose();
  }

  void _confirm() {
    Navigator.of(context).pop(PostingDialogResult(
      date: _date,
      instrument: widget.bookType.needsInstrument
          ? InstrumentInput(instrumentId: _instrumentId, instrumentNumber: _number.text, instrumentDate: _instrumentDate)
          : const InstrumentInput(),
      remarks: _remarks.text.trim().isEmpty ? null : _remarks.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateUtils.dateOnly(DateTime.now());
    final first = widget.firstDate ?? DateTime(today.year - 1, 4, 1);
    return EscapePoppableWrapperV2(
      child: AlertDialog(
        backgroundColor: Colors.white,
        titlePadding: ImprestDialogTitle.titlePadding,
        contentPadding: ImprestDialogTitle.contentPadding,
        actionsPadding: ImprestDialogTitle.actionsPadding,
        title: ImprestDialogTitle(widget.title),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.message, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textGreyColor)),
                if (widget.entries.isNotEmpty) ...[
                  const Gap(AppSpacing.md),
                  _JournalPreview(entries: widget.entries),
                ],
                const Gap(AppSpacing.sm),
                FormColumnWidget(
                  label: widget.dateLabel,
                  isRequired: true,
                  child: CustomDateInput(
                    initialDate: _date,
                    firstDate: first,
                    lastDate: today,
                    focusNode: _dateFocus,
                    onDateSelected: (d) => setState(() => _date = d),
                    onInvalidDate: (_, __) {},
                  ),
                ),
                if (widget.bookType.needsInstrument) ...[
                  FormColumnWidget(
                    label: 'Instrument',
                    isRequired: true,
                    child: CustomDropdown<int>(
                      items: widget.instruments.map((e) => e.key).toList(),
                      itemLabel: (id) => widget.instruments.firstWhere((e) => e.key == id).value,
                      value: _instrumentId,
                      focusNode: _instrumentFocus,
                      dropdownWidth: 420,
                      hint: 'Choose',
                      onChanged: (v) {
                        setState(() => _instrumentId = v);
                        _numberFocus.requestFocus();
                      },
                    ),
                  ),
                  FormColumnWidget(
                    label: 'Instrument number',
                    isRequired: true,
                    child: CustomTextField(
                      controller: _number,
                      focusNode: _numberFocus,
                      onFieldSubmitted: (_) => _instrumentDateFocus.requestFocus(),
                    ),
                  ),
                  FormColumnWidget(
                    label: 'Instrument date',
                    isRequired: true,
                    child: CustomDateInput(
                      initialDate: _instrumentDate,
                      firstDate: first,
                      lastDate: today.add(const Duration(days: 90)),
                      focusNode: _instrumentDateFocus,
                      onDateSelected: (d) => setState(() => _instrumentDate = d),
                      onInvalidDate: (_, __) {},
                    ),
                  ),
                ],
                if (widget.showRemarks)
                  FormColumnWidget(
                    label: 'Remarks',
                    child: withSemanticsId(
                      ImprestIds.dialogRemarks,
                      CustomTextField(controller: _remarks, focusNode: _remarksFocus, maxLines: 2, onFieldSubmitted: (_) => _confirm()),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          withSemanticsId(ImprestIds.dialogCancel, AppOutlinedButton(label: 'Cancel', onPressed: () => Navigator.of(context).pop())),
          withSemanticsId(
            ImprestIds.dialogConfirm,
            AppPrimaryButton(label: widget.confirmLabel, focusNode: _confirmFocus, onPressed: _date == null ? null : _confirm),
          ),
        ],
      ),
    );
  }
}

/// "Journal to be posted": one row per line (Dr/Cr tag, account, amount) in a
/// light bordered box (radius 8, padding 12; 12 px header, 13 px rows).
class _JournalPreview extends StatelessWidget {
  const _JournalPreview({required this.entries});

  final List<PostingEntry> entries;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderColorGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Journal to be posted', style: TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
          const Gap(AppSpacing.sm),
          for (final e in entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
              child: Row(children: [
                Container(
                  width: 28,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    color: (e.debit ? primary : AppColors.statusAccepted).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(e.debit ? 'Dr' : 'Cr',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: e.debit ? primary : AppColors.statusAccepted)),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Padding(
                    // Credit lines are indented, as in a journal.
                    padding: EdgeInsets.only(left: e.debit ? 0 : AppSpacing.lg),
                    child: Text(e.account,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                  ),
                ),
                Text(e.amount, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
        ],
      ),
    );
  }
}
