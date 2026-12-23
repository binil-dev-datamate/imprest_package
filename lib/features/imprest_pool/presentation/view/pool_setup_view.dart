import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_lookup/domain/repositories/imprest_lookup_repository.dart';
import 'package:imprest_cash/features/imprest_pool/data/model/api/pool_requests.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view_model/imprest_pool_cubit.dart';
import 'package:imprest_cash/shared/components/responsive_form_card.dart';
import 'package:imprest_cash/shared/components/responsive_form_section.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_layout.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:imprest_cash/shared/widgets/dropdown/custom_multi_select_dropdown.dart';
import 'package:imprest_cash/shared/widgets/dropdown/custom_searchable_dropdown.dart';
import 'package:imprest_cash/shared/widgets/form_row.dart';
import 'package:imprest_cash/shared/widgets/textfield.dart';
import 'package:imprest_cash/theme/colors.dart';

const _setupLookups = [LookupKind.users, LookupKind.assetAccounts, LookupKind.expenseAccounts, LookupKind.books];

/// Pool setup (IMP-01): one pool per branch. Pops `true` once created.
class PoolSetupView extends StatelessWidget {
  const PoolSetupView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ImprestPoolCubit>()..loadLookups(_setupLookups),
      child: const _PoolSetupForm(),
    );
  }
}

class _PoolSetupForm extends StatefulWidget {
  const _PoolSetupForm();

  @override
  State<_PoolSetupForm> createState() => _PoolSetupFormState();
}

class _PoolSetupFormState extends State<_PoolSetupForm> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  final _nameFocus = FocusNode();
  final _amountFocus = FocusNode();
  final _custodianFocus = FocusNode();
  final _advanceFocus = FocusNode();
  final _fundingFocus = FocusNode();
  final _refillFocus = FocusNode();
  final _expenseFocus = FocusNode();
  final _saveFocus = FocusNode();

  LookupItem? _custodian;
  LookupItem? _advance;
  LookupItem? _fundingBook;
  LookupItem? _refillBook;
  final Set<int> _expenseIds = {};

  @override
  void dispose() {
    for (final c in [_name, _amount]) {
      c.dispose();
    }
    for (final n in [_nameFocus, _amountFocus, _custodianFocus, _advanceFocus, _fundingFocus, _refillFocus, _expenseFocus, _saveFocus]) {
      n.dispose();
    }
    super.dispose();
  }

  void _save() {
    context.read<ImprestPoolCubit>().createPool(CreatePoolReq(
          name: _name.text,
          fixedAmount: parseAmount(_amount.text) ?? 0,
          custodianUserId: _custodian?.id ?? 0,
          advanceAccountId: _advance?.id ?? 0,
          fundingBookId: _fundingBook?.id ?? 0,
          refillBookId: _refillBook?.id ?? 0,
          allowedExpenseAccountIds: _expenseIds.toList(),
        ));
  }

  Widget _search(
    String id,
    List<LookupItem> items,
    LookupItem? selected,
    FocusNode focus,
    FocusNode? next,
    ValueChanged<LookupItem?> onChanged, {
    String hint = 'Choose',
  }) =>
      withSemanticsId(
        id,
        CustomSearchableDropdownWidget<LookupItem>(
          items: items,
          selectedItem: selected,
          focusNode: focus,
          hint: hint,
          itemBuilder: (i) => Padding(padding: const EdgeInsets.all(AppSpacing.sm), child: Text(i.display)),
          titleBuilder: (i) => i.display,
          searchStringBuilder: (i) => i.display,
          onChanged: (v) {
            onChanged(v);
            next?.requestFocus();
          },
        ),
      );

  /// Searchable multi-select (as Accounting uses for long lists) with the
  /// chosen names listed underneath in 12 px grey.
  Widget _expensePicker(List<LookupItem> expense) {
    final selected = expense.where((a) => _expenseIds.contains(a.id)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomMultiSelectSearchableDropdownWidget<LookupItem>(
          semanticsIdentifier: ImprestIds.poolSetupAccounts,
          items: expense,
          selectedItems: selected,
          focusNode: _expenseFocus,
          hint: 'Choose expense accounts',
          dropdownBoxWidth: 420,
          itemsSelectedTextBuilder: (n) => '$n accounts selected',
          itemBuilder: (a) => Text(a.display),
          titleBuilder: (a) => a.display,
          searchStringBuilder: (a) => a.display,
          onChanged: (items) => setState(() => _expenseIds
            ..clear()
            ..addAll(items.map((a) => a.id))),
          onDone: (_) => _saveFocus.requestFocus(),
        ),
        if (selected.length > 1) ...[
          const Gap(AppSpacing.xs),
          Text(
            selected.map((a) => a.name).join(', '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textGreyColor),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestPoolCubit>();
    return ImprestPage(
      title: 'Set Up Imprest Pool',
      semanticsId: ImprestIds.poolSetupForm,
      groupedShortcuts: ImprestPage.altShortcut(LogicalKeyboardKey.keyS, _save),
      body: BlocConsumer<ImprestPoolCubit, ImprestPoolState>(
        listener: (context, state) {
          if (state is PoolActionFailure) showImprestFailure(context, state.failure);
          if (state is PoolActionSuccess) {
            showImprestSuccess(context, state.message);
            context.pop(true);
          }
        },
        buildWhen: (_, s) => s is PoolLookupStates || s is PoolActionStates,
        builder: (context, state) {
          if (state is PoolLookupsFailure) {
            return CustomErrorWidget(
                message: state.failure.message, errorType: state.failure.reason, onRetry: () => cubit.loadLookups(_setupLookups));
          }
          if (state is PoolLookupsLoading || state is PoolInitial) return const Center(child: CircularProgressIndicator());
          final busy = state is PoolActionInProgress;
          final books = cubit.lookup(LookupKind.books);
          final expense = cubit.lookup(LookupKind.expenseAccounts).where((a) => a.isActive).toList();
          return ResponsiveFormCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ImprestInfoNote(
                    'After you create the pool, someone with permission funds it and the custodian signs for the cash. Requests can start once it is active.'),
                ImprestGaps.section,
                const ImprestSectionTitle('Pool', subtitle: 'Name, size and who looks after the cash.'),
                ImprestGaps.titleToBody,
                ResponsiveFormSection(fields: [
                  FormSectionField(
                    span: FormFieldSpan.half,
                    child: FormColumnWidget(
                      label: 'Pool name',
                      isRequired: true,
                      child: withSemanticsId(
                        ImprestIds.poolSetupName,
                        CustomTextField(
                          controller: _name,
                          focusNode: _nameFocus,
                          autoFocus: true,
                          maxLength: 150,
                          onFieldSubmitted: (_) => _amountFocus.requestFocus(),
                        ),
                      ),
                    ),
                  ),
                  FormSectionField(
                    span: FormFieldSpan.quarter,
                    child: ImprestFieldWithHint(
                      hint: 'Cash the pool holds when it is full.',
                      field: FormColumnWidget(
                      label: 'Fixed amount',
                      isRequired: true,
                      child: withSemanticsId(
                        ImprestIds.poolSetupAmount,
                        CustomTextField(
                          controller: _amount,
                          focusNode: _amountFocus,
                          textAlign: TextAlign.right,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: amountInputFormatters(),
                          onFieldSubmitted: (_) => _custodianFocus.requestFocus(),
                        ),
                      ),
                    ),
                    ),
                  ),
                  FormSectionField(
                    span: FormFieldSpan.quarter,
                    child: ImprestFieldWithHint(
                      hint: 'Keeps the cash box and signs for the cash.',
                      field: FormColumnWidget(
                      label: 'Custodian',
                      isRequired: true,
                      child: _search(ImprestIds.poolSetupCustodian, cubit.lookup(LookupKind.users), _custodian, _custodianFocus,
                          _advanceFocus, (v) => setState(() => _custodian = v)),
                    ),
                    ),
                  ),
                ]),
                ImprestGaps.section,
                const ImprestSectionTitle('Accounts and books', subtitle: 'Where the money is held and which books pay it in.'),
                ImprestGaps.titleToBody,
                ResponsiveFormSection(fields: [
                  FormSectionField(
                    span: FormFieldSpan.half,
                    child: ImprestFieldWithHint(
                      hint: 'Asset account that carries the pool\'s cash in the books.',
                      field: FormColumnWidget(
                      label: 'Advance account (asset)',
                      isRequired: true,
                      child: _search(ImprestIds.poolSetupAdvance, cubit.lookup(LookupKind.assetAccounts), _advance, _advanceFocus,
                          _fundingFocus, (v) => setState(() => _advance = v)),
                    ),
                    ),
                  ),
                  FormSectionField(
                    span: FormFieldSpan.quarter,
                    child: ImprestFieldWithHint(
                      hint: 'Pays the cash into the pool when it is funded.',
                      field: FormColumnWidget(
                      label: 'Funding book',
                      isRequired: true,
                      child: _search(ImprestIds.poolSetupFundingBook, books, _fundingBook, _fundingFocus, _refillFocus,
                          (v) => setState(() => _fundingBook = v)),
                    ),
                    ),
                  ),
                  FormSectionField(
                    span: FormFieldSpan.quarter,
                    child: ImprestFieldWithHint(
                      hint: 'Pays spent cash back into the pool at each refill.',
                      field: FormColumnWidget(
                      label: 'Refill book',
                      isRequired: true,
                      child: _search(ImprestIds.poolSetupRefillBook, books, _refillBook, _refillFocus, _expenseFocus,
                          (v) => setState(() => _refillBook = v)),
                    ),
                    ),
                  ),
                ]),
                ImprestGaps.section,
                const ImprestSectionTitle('Expense accounts', subtitle: 'Bills from this pool can only be booked to these accounts.'),
                ImprestGaps.titleToBody,
                ResponsiveFormSection(fields: [
                  FormSectionField(
                    span: FormFieldSpan.half,
                    child: FormColumnWidget(
                      label: 'Expense accounts this pool may pay',
                      isRequired: true,
                      child: _expensePicker(expense),
                    ),
                  ),
                ]),
                ImprestGaps.section,
                ResponsiveFormActionBar(actions: [
                  withSemanticsId(
                    ImprestIds.poolSetupSave,
                    Tooltip(
                      message: 'Create pool (Alt + S)',
                      child: AppPrimaryButton(label: 'Create pool', focusNode: _saveFocus, onPressed: busy ? null : _save),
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
