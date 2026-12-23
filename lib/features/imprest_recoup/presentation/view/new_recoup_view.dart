import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/imprest/instrument_input.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_recoup/data/model/api/recoup_requests.dart';
import 'package:imprest_cash/features/imprest_recoup/presentation/view_model/imprest_recoup_cubit.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/shared/components/responsive_form_card.dart';
import 'package:imprest_cash/shared/components/responsive_form_section.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_layout.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_date_input.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:imprest_cash/shared/widgets/dialog_box.dart';
import 'package:imprest_cash/shared/widgets/dropdown.dart';
import 'package:imprest_cash/shared/widgets/form_row.dart';
import 'package:imprest_cash/shared/widgets/textfield.dart';
import 'package:imprest_cash/theme/colors.dart';

/// New refill (IMP-10): sweeps every signed invoice and posts one journal
/// dated the refill date (decision D19).
class NewRecoupView extends StatelessWidget {
  const NewRecoupView({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => getIt<ImprestRecoupCubit>()..loadNewForm(), child: const _NewRecoupForm());
}

class _NewRecoupForm extends StatefulWidget {
  const _NewRecoupForm();

  @override
  State<_NewRecoupForm> createState() => _NewRecoupFormState();
}

class _NewRecoupFormState extends State<_NewRecoupForm> {
  RecoupType _type = RecoupType.regular;
  int? _bookId;
  DateTime? _refillDate = DateUtils.dateOnly(DateTime.now());
  int? _instrumentId;
  DateTime? _instrumentDate = DateUtils.dateOnly(DateTime.now());
  final _number = TextEditingController();
  final _remarks = TextEditingController();
  final _focus = List.generate(8, (_) => FocusNode());

  @override
  void dispose() {
    _number.dispose();
    _remarks.dispose();
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _post() async {
    final cubit = context.read<ImprestRecoupCubit>();
    final pool = cubit.pool;
    if (pool == null) return;
    final bookType = cubit.bookTypeOf(_bookId);
    final book = cubit.books.where((b) => b.id == (_bookId ?? pool.refillBookId)).firstOrNull?.name ?? pool.refillBookName;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => DialogBox.custom(
        heading: 'Post refill',
        messageText: 'Posts one journal for ${ImprestFormat.money(cubit.eligibleTotal, precision: pool.decimalPrecision)}: '
            'debit the expense accounts of ${cubit.eligible.length} signed invoice(s), credit $book. Continue?',
        severity: DialogSeverity.info,
        actions: [
          AppOutlinedButton(label: 'Cancel', onPressed: () => Navigator.of(ctx).pop(false)),
          const Gap(AppSpacing.md),
          AppPrimaryButton(label: 'Post refill', onPressed: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await cubit.create(CreateRecoupReq(
      type: _type.wire,
      bookId: _bookId,
      refillDate: _refillDate,
      instrument: bookType.needsInstrument
          ? InstrumentInput(instrumentId: _instrumentId, instrumentNumber: _number.text, instrumentDate: _instrumentDate)
          : const InstrumentInput(),
      remarks: _remarks.text,
    ));
  }

  Widget _requestRow(RequestDetail r, String trailing, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.sm),
        child: Row(children: [
          Expanded(flex: 2, child: Text(r.number)),
          Expanded(flex: 2, child: Text(ImprestFormat.text(r.closureNumber))),
          Expanded(flex: 3, child: Text(r.requesterName)),
          Expanded(flex: 3, child: Text(r.departmentName)),
          Expanded(flex: 3, child: Text(trailing, textAlign: TextAlign.right, style: TextStyle(color: color))),
        ]),
      );

  /// Column headings for the invoice rows (12 px w600 grey, light tint).
  Widget _headerRow(String last) => Container(
        decoration: BoxDecoration(
          color: AppColors.appThemeColorLight.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(6),
        ),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.sm),
        child: Row(children: [
          const Expanded(flex: 2, child: Text('Request', style: _headStyle)),
          const Expanded(flex: 2, child: Text('Invoice', style: _headStyle)),
          const Expanded(flex: 3, child: Text('Person', style: _headStyle)),
          const Expanded(flex: 3, child: Text('Department', style: _headStyle)),
          Expanded(flex: 3, child: Text(last, textAlign: TextAlign.right, style: _headStyle)),
        ]),
      );

  static const _headStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textGreyColor);

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestRecoupCubit>();
    final theme = Theme.of(context);
    return ImprestPage(
      title: 'New Refill',
      semanticsId: ImprestIds.recoupNewForm,
      groupedShortcuts: ImprestPage.altShortcut(LogicalKeyboardKey.keyS, _post),
      body: BlocConsumer<ImprestRecoupCubit, ImprestRecoupState>(
        listener: (context, state) {
          if (state is RecoupActionFailure) showImprestFailure(context, state.failure);
          if (state is RecoupActionSuccess) {
            showImprestSuccess(context, state.message);
            context.pushReplacement(ImprestRoutes.recoupDetail(state.recoup.id));
          }
        },
        builder: (context, state) {
          if (state is RecoupLoadFailure) {
            return CustomErrorWidget(message: state.failure.message, errorType: state.failure.reason, onRetry: cubit.loadNewForm);
          }
          final pool = cubit.pool;
          if (pool == null || state is RecoupLoading || state is RecoupInitial) return const Center(child: CircularProgressIndicator());
          final busy = state is RecoupActionInProgress;
          final bookType = cubit.bookTypeOf(_bookId);
          final today = DateUtils.dateOnly(DateTime.now());
          final p = pool.decimalPrecision;
          return ResponsiveFormCard(
            maxWidth: 1100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ImprestSectionTitle('Posting',
                    subtitle: 'One journal: debit the expense accounts of the invoices below, credit the book you pay from.'),
                ImprestGaps.titleToBody,
                ResponsiveFormSection(fields: [
                  FormSectionField(
                    span: FormFieldSpan.quarter,
                    child: ImprestFieldWithHint(
                      field: FormColumnWidget(
                        label: 'Type',
                        child: CustomDropdown<RecoupType>(
                          items: const [RecoupType.regular, RecoupType.emergency],
                          value: _type,
                          focusNode: _focus[0],
                          itemLabel: (t) => t.label,
                          onChanged: (t) => setState(() => _type = t ?? RecoupType.regular),
                        ),
                      ),
                      hint: _type == RecoupType.regular
                          ? 'Follows the policy: may need every request settled first.'
                          : 'Refills now, even while some requests are still open.',
                    ),
                  ),
                  FormSectionField(
                    span: FormFieldSpan.half,
                    child: FormColumnWidget(
                      label: 'Pay from book',
                      child: CustomDropdown<int?>(
                        items: [null, ...cubit.books.map((b) => b.id)],
                        value: _bookId,
                        focusNode: _focus[1],
                        dropdownWidth: 360,
                        itemLabel: (id) => id == null
                            ? 'Pool refill book (${pool.refillBookName})'
                            : cubit.books.firstWhere((b) => b.id == id).display,
                        onChanged: (id) => setState(() => _bookId = id),
                      ),
                    ),
                  ),
                  FormSectionField(
                    span: FormFieldSpan.quarter,
                    child: FormColumnWidget(
                      label: 'Refill date',
                      isRequired: true,
                      child: CustomDateInput(
                        initialDate: _refillDate,
                        firstDate: cubit.earliestRefillDate ?? DateTime(today.year - 1, 4, 1),
                        lastDate: today,
                        focusNode: _focus[2],
                        onDateSelected: (d) => setState(() => _refillDate = d),
                        onInvalidDate: (_, __) {},
                      ),
                    ),
                  ),
                  if (bookType.needsInstrument) ...[
                    FormSectionField(
                      span: FormFieldSpan.quarter,
                      child: FormColumnWidget(
                        label: 'Instrument',
                        isRequired: true,
                        child: CustomDropdown<int>(
                          items: cubit.instruments.map((i) => i.id).toList(),
                          value: _instrumentId,
                          focusNode: _focus[3],
                          hint: 'Choose',
                          itemLabel: (id) => cubit.instruments.firstWhere((i) => i.id == id).name,
                          onChanged: (id) => setState(() => _instrumentId = id),
                        ),
                      ),
                    ),
                    FormSectionField(
                      span: FormFieldSpan.quarter,
                      child: FormColumnWidget(
                        label: 'Instrument number',
                        isRequired: true,
                        child: CustomTextField(controller: _number, focusNode: _focus[4], onFieldSubmitted: (_) => _focus[5].requestFocus()),
                      ),
                    ),
                    FormSectionField(
                      span: FormFieldSpan.quarter,
                      child: FormColumnWidget(
                        label: 'Instrument date',
                        isRequired: true,
                        child: CustomDateInput(
                          initialDate: _instrumentDate,
                          firstDate: DateTime(today.year - 1),
                          lastDate: today.add(const Duration(days: 90)),
                          focusNode: _focus[5],
                          onDateSelected: (d) => setState(() => _instrumentDate = d),
                          onInvalidDate: (_, __) {},
                        ),
                      ),
                    ),
                  ],
                  FormSectionField(
                    startNewRow: true,
                    child: FormColumnWidget(
                      label: 'Remarks',
                      child: CustomTextField(controller: _remarks, focusNode: _focus[6], onFieldSubmitted: (_) => _focus[7].requestFocus()),
                    ),
                  ),
                ]),
                ImprestGaps.section,
                ImprestSectionTitle('Invoices in this refill (${cubit.eligible.length})',
                    subtitle: 'Requests whose covering note is signed. Each is paid back at its accepted bill total.'),
                ImprestGaps.titleToBody,
                if (cubit.eligible.isEmpty)
                  const ImprestInfoNote('No signed invoices are waiting. Covering notes must be signed first.')
                else ...[
                  _headerRow('Amount'),
                  for (final r in cubit.eligible)
                    _requestRow(r, ImprestFormat.money(ImprestRecoupCubit.invoiceTotal(r), precision: p)),
                  const Divider(height: AppSpacing.lg, color: AppColors.borderColorGrey),
                  Row(children: [
                    const Spacer(),
                    const Text('Refill amount', style: TextStyle(fontSize: 13, color: AppColors.textGreyColor)),
                    const Gap(AppSpacing.md),
                    Text(ImprestFormat.money(cubit.eligibleTotal, precision: p),
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  ]),
                ],
                if (cubit.blocked.isNotEmpty) ...[
                  ImprestGaps.section,
                  ImprestSectionTitle('Not included yet (${cubit.blocked.length})',
                      subtitle: 'These requests are still open. Finish them to include them in a later refill.'),
                  ImprestGaps.titleToBody,
                  _headerRow('Why not'),
                  for (final b in cubit.blocked) _requestRow(b.request, b.reason, color: AppColors.statusPending),
                ],
                ImprestGaps.section,
                ResponsiveFormActionBar(actions: [
                  withSemanticsId(
                    ImprestIds.recoupSave,
                    Tooltip(
                      message: 'Post refill (Alt + S)',
                      child: AppPrimaryButton(
                        label: 'Post refill',
                        focusNode: _focus[7],
                        onPressed: busy || cubit.eligible.isEmpty ? null : _post,
                      ),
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
