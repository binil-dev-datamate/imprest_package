import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_bill/data/entities/bill_entities.dart';
import 'package:imprest_cash/features/imprest_bill/data/model/api/bill_requests.dart';
import 'package:imprest_cash/features/imprest_bill/data/model/bill_form.dart';
import 'package:imprest_cash/features/imprest_bill/presentation/view_model/imprest_bill_cubit.dart';
import 'package:imprest_cash/shared/imprest/imprest_attachment_link.dart';
import 'package:imprest_cash/shared/components/responsive_form_card.dart';
import 'package:imprest_cash/shared/components/responsive_form_section.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_layout.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_date_input.dart';
import 'package:imprest_cash/shared/widgets/form_checkbox_row.dart';
import 'package:imprest_cash/shared/widgets/form_row.dart';
import 'package:imprest_cash/shared/widgets/snackbar.dart';
import 'package:imprest_cash/shared/widgets/textfield.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Add or correct a bill (IMP-06), laid out like the Cash Book entry:
/// header, line items, total, attachments and the two confirmations.
/// Pops `true` once saved.
class BillEntryView extends StatelessWidget {
  const BillEntryView({super.key, required this.requestId, this.bill, this.earliestDate});

  final int requestId;
  final Bill? bill;

  /// First allowed bill date (issue date, else request date).
  final DateTime? earliestDate;

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => getIt<ImprestBillCubit>(), child: _BillEntryForm(requestId: requestId, bill: bill, earliestDate: earliestDate));
}

class _BillEntryForm extends StatefulWidget {
  const _BillEntryForm({required this.requestId, this.bill, this.earliestDate});
  final int requestId;
  final Bill? bill;
  final DateTime? earliestDate;

  @override
  State<_BillEntryForm> createState() => _BillEntryFormState();
}

class _BillEntryFormState extends State<_BillEntryForm> {
  late final BillForm _form = BillForm(existing: widget.bill);
  final _addLineFocus = FocusNode();
  final _attachFocus = FocusNode();
  final _certifiedFocus = FocusNode();
  final _paperFocus = FocusNode();

  @override
  void dispose() {
    _form.dispose();
    for (final f in [_addLineFocus, _attachFocus, _certifiedFocus, _paperFocus]) {
      f.dispose();
    }
    super.dispose();
  }

  void _save() => context.read<ImprestBillCubit>().save(requestId: widget.requestId, form: _form, existing: widget.bill, issuedDate: widget.earliestDate);

  void _addLine() {
    final line = _form.addLine();
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => line.descriptionFocus.requestFocus());
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: true,
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
    );
    if (result == null || !mounted) return;
    final skipped = <String>[];
    setState(() {
      for (final f in result.files) {
        final mime = AttachmentInput.mimeFor(f.name);
        final bytes = f.bytes;
        if (mime == null || bytes == null) {
          skipped.add(f.name);
          continue;
        }
        _form.newAttachments.add(AttachmentInput(fileName: f.name, mimeType: mime, base64Content: base64Encode(bytes), sizeBytes: bytes.length));
      }
    });
    if (skipped.isNotEmpty) {
      showCustomSnackBar(context: context, message: 'Not added: ${skipped.join(', ')}', type: SnackBarType.alert);
    }
  }

  Widget _header() => ResponsiveFormSection(fields: [
        FormSectionField(
          span: FormFieldSpan.quarter,
          child: FormColumnWidget(
            label: 'Bill number',
            isRequired: true,
            child: withSemanticsId(
              ImprestIds.billNumber,
              CustomTextField(
                controller: _form.billNumber,
                focusNode: _form.billNumberFocus,
                autoFocus: true,
                onFieldSubmitted: (_) => _form.billDateFocus.requestFocus(),
              ),
            ),
          ),
        ),
        FormSectionField(
          span: FormFieldSpan.quarter,
          child: FormColumnWidget(
            label: 'Bill date',
            isRequired: true,
            child: withSemanticsId(
              ImprestIds.billDate,
              CustomDateInput(
                initialDate: _form.billDate,
                firstDate: widget.earliestDate ?? DateTime(DateTime.now().year - 1),
                lastDate: DateUtils.dateOnly(DateTime.now()),
                focusNode: _form.billDateFocus,
                onDateSelected: (d) {
                  _form.billDate = d;
                  _form.usageFocus.requestFocus();
                },
                onInvalidDate: (_, __) {},
              ),
            ),
          ),
        ),
        FormSectionField(
          span: FormFieldSpan.half,
          child: FormColumnWidget(
            label: 'Used for',
            isRequired: true,
            child: withSemanticsId(
              ImprestIds.billUsage,
              CustomTextField(
                controller: _form.usage,
                focusNode: _form.usageFocus,
                onFieldSubmitted: (_) => _form.placeFocus.requestFocus(),
              ),
            ),
          ),
        ),
        FormSectionField(
          span: FormFieldSpan.half,
          child: FormColumnWidget(
            label: 'Place',
            child: withSemanticsId(
              ImprestIds.billPlace,
              CustomTextField(
                controller: _form.place,
                focusNode: _form.placeFocus,
                onFieldSubmitted: (_) => _form.lines.first.descriptionFocus.requestFocus(),
              ),
            ),
          ),
        ),
      ]);

  static const _lineHeaderStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textGreyColor);

  Widget _lines(ThemeData theme) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.appThemeColorLight.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(6),
            ),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.sm),
            child: const Row(children: [
              SizedBox(width: 32, child: Text('#', style: _lineHeaderStyle)),
              Expanded(child: Text('Description', style: _lineHeaderStyle)),
              SizedBox(width: 160, child: Text('Amount', textAlign: TextAlign.right, style: _lineHeaderStyle)),
              SizedBox(width: 40),
            ]),
          ),
          for (var i = 0; i < _form.lines.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs, horizontal: AppSpacing.sm),
              child: Row(children: [
                SizedBox(width: 32, child: Text('${i + 1}')),
                Expanded(
                  child: withSemanticsId(
                    ImprestIds.billLineDescription(i),
                    CustomTextField(
                      controller: _form.lines[i].description,
                      focusNode: _form.lines[i].descriptionFocus,
                      onFieldSubmitted: (_) => _form.lines[i].amountFocus.requestFocus(),
                    ),
                  ),
                ),
                const Gap(AppSpacing.sm),
                SizedBox(
                  width: 150,
                  child: withSemanticsId(
                    ImprestIds.billLineAmount(i),
                    CustomTextField(
                      controller: _form.lines[i].amount,
                      focusNode: _form.lines[i].amountFocus,
                      textAlign: TextAlign.right,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: amountInputFormatters(),
                      onChanged: (_) => setState(() {}),
                      onFieldSubmitted: (_) => i == _form.lines.length - 1 ? _addLineFocus.requestFocus() : _form.lines[i + 1].descriptionFocus.requestFocus(),
                    ),
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: IconButton(
                    tooltip: 'Remove line',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: _form.lines.length == 1 ? null : () => setState(() => _form.removeLine(_form.lines[i])),
                  ),
                ),
              ]),
            ),
          const Gap(AppSpacing.sm),
          Row(children: [
            withSemanticsId(
              ImprestIds.billAddLine,
              AppOutlinedButton(label: 'Add line', focusNode: _addLineFocus, onPressed: _addLine),
            ),
            const Spacer(),
            const Text('Total', style: TextStyle(fontSize: 13, color: AppColors.textGreyColor)),
            const Gap(AppSpacing.md),
            Text(ImprestFormat.money(_form.total), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(width: 40),
          ]),
        ],
      );

  Widget _attachments() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, crossAxisAlignment: WrapCrossAlignment.center, children: [
            withSemanticsId(
              ImprestIds.billAttach,
              AppOutlinedButton(
                label: widget.bill == null ? 'Attach bill photo or PDF' : 'Attach more files',
                focusNode: _attachFocus,
                onPressed: _pickFiles,
              ),
            ),
            for (final a in _form.existingAttachments) ImprestAttachmentLink(icon: Icons.attach_file, label: a.fileName),
            for (final a in _form.newAttachments)
              ImprestAttachmentLink(
                icon: Icons.upload_file,
                label: '${a.fileName} (${(a.sizeBytes / 1024).ceil()} KB)',
                onRemove: () => setState(() => _form.newAttachments.remove(a)),
              ),
          ]),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ImprestPage(
      title: widget.bill == null ? 'Add Bill' : 'Correct Bill ${widget.bill!.billNumber}',
      semanticsId: ImprestIds.billForm,
      groupedShortcuts: ImprestPage.altShortcut(LogicalKeyboardKey.keyS, _save),
      body: BlocConsumer<ImprestBillCubit, ImprestBillState>(
        listener: (context, state) {
          if (state is BillActionFailure) showImprestFailure(context, state.failure);
          if (state is BillActionSuccess) {
            showImprestSuccess(context, state.message);
            context.pop(true);
          }
        },
        buildWhen: (_, s) => s is BillActionStates,
        builder: (context, state) {
          final busy = state is BillActionInProgress;
          return ResponsiveFormCard(
            maxWidth: 1000,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.bill?.returnReason != null) ...[
                  ImprestInfoNote('Returned to you: ${widget.bill!.returnReason}. Fix it and save again.', tone: ImprestNoteTone.warning),
                  ImprestGaps.section,
                ],
                const ImprestSectionTitle('Bill details', subtitle: 'What the money was spent on, from the paper bill.'),
                ImprestGaps.titleToBody,
                _header(),
                ImprestGaps.section,
                const ImprestSectionTitle('Lines', subtitle: 'One line per item. The bill total must be within the pool\'s per-expense limit.'),
                ImprestGaps.titleToBody,
                _lines(theme),
                ImprestGaps.section,
                const ImprestSectionTitle('Attachments',
                    subtitle: 'A photo or PDF of the bill: JPEG, PNG, WebP or PDF, up to 10 MB each. Files are virus-scanned on upload.'),
                ImprestGaps.titleToBody,
                _attachments(),
                ImprestGaps.section,
                const ImprestSectionTitle('Certification'),
                const Gap(AppSpacing.sm),
                withSemanticsId(
                  ImprestIds.billCertified,
                  FormCheckboxRow(
                    label: 'I certify this expense was for official work and the bill is genuine',
                    value: _form.certified,
                    focusNode: _certifiedFocus,
                    onChanged: (v) => setState(() => _form.certified = v ?? false),
                    onFieldSubmitted: () => _paperFocus.requestFocus(),
                  ),
                ),
                withSemanticsId(
                  ImprestIds.billPaper,
                  FormCheckboxRow(
                    label: 'I handed the paper bill to the custodian',
                    value: _form.paperBillReceived,
                    focusNode: _paperFocus,
                    onChanged: (v) => setState(() => _form.paperBillReceived = v ?? false),
                    onFieldSubmitted: () => _form.saveFocus.requestFocus(),
                  ),
                ),
                const Gap(AppSpacing.xl),
                ResponsiveFormActionBar(actions: [
                  withSemanticsId(
                    ImprestIds.billSave,
                    Tooltip(
                      message: 'Save bill (Alt + S)',
                      child: AppPrimaryButton(label: 'Save bill', focusNode: _form.saveFocus, onPressed: busy ? null : _save),
                    ),
                  ),
                ]),
              ],
            ),
          );
        },
      ),
    );
  }
}
