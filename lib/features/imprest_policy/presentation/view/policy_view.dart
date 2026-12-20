import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_policy/data/entities/policy_entities.dart';
import 'package:imprest_cash/features/imprest_policy/data/model/api/policy_requests.dart';
import 'package:imprest_cash/features/imprest_policy/presentation/view_model/imprest_policy_cubit.dart';
import 'package:imprest_cash/shared/components/responsive_form_card.dart';
import 'package:imprest_cash/shared/components/responsive_form_section.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_input_dialog.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/imprest/imprest_session.dart';
import 'package:imprest_cash/shared/widgets/form_checkbox_row.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:imprest_cash/shared/widgets/dropdown/custom_searchable_dropdown.dart';
import 'package:imprest_cash/shared/widgets/form_row.dart';
import 'package:imprest_cash/shared/widgets/textfield.dart';
import 'package:imprest_cash/utils/dialogs/delete_confirmation_dialog.dart';

/// Spending policy and per-person limits (IMP-03). Read-only without
/// `imprestpolicy.update`.
class PolicyView extends StatelessWidget {
  const PolicyView({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => getIt<ImprestPolicyCubit>()..load(), child: const _PolicyBody());
}

class _PolicyBody extends StatefulWidget {
  const _PolicyBody();

  @override
  State<_PolicyBody> createState() => _PolicyBodyState();
}

class _PolicyBodyState extends State<_PolicyBody> {
  final _perExpense = TextEditingController();
  final _perPerson = TextEditingController();
  final _lowCash = TextEditingController();
  final _dueDays = TextEditingController();
  final _focus = List.generate(6, (_) => FocusNode());
  bool _filled = false;
  bool _fullCycle = false;

  @override
  void dispose() {
    for (final c in [_perExpense, _perPerson, _lowCash, _dueDays]) {
      c.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  void _fill(PoolPolicy p) {
    if (_filled) return;
    _filled = true;
    _perExpense.text = p.perExpenseLimit.toStringAsFixed(p.decimalPrecision);
    _perPerson.text = p.defaultPersonLimit.toStringAsFixed(p.decimalPrecision);
    _lowCash.text = '${p.lowBalanceAlertPercent ?? PoolPolicy.defaultLowBalancePercent}';
    _dueDays.text = '${p.settlementDueDays ?? PoolPolicy.defaultSettlementDays}';
    _fullCycle = p.requireFullCycleClosure;
  }

  void _save() {
    final cubit = context.read<ImprestPolicyCubit>();
    if (!cubit.canEdit) return;
    cubit.save(UpdatePolicyReq(
          perExpenseLimit: parseAmount(_perExpense.text) ?? 0,
          defaultPersonLimit: parseAmount(_perPerson.text) ?? 0,
          lowBalanceAlertPercent: int.tryParse(_lowCash.text),
          settlementDueDays: int.tryParse(_dueDays.text),
          requireFullCycleClosure: _fullCycle,
        ));
  }

  Future<void> _addOrEdit({PersonLimit? existing}) async {
    final cubit = context.read<ImprestPolicyCubit>();
    final me = imprestCurrentUserId();
    LookupItem? person = existing == null ? null : LookupItem(id: existing.userId, name: existing.userName);
    final focus = FocusNode();
    final result = await showImprestInputDialog(
      context,
      title: existing == null ? 'Set a person limit' : 'Change limit for ${existing.userName}',
      message: 'Overrides the default person limit. You cannot set your own limit.',
      confirmLabel: 'Save limit',
      amountLabel: 'Limit amount',
      initialAmount: existing?.limitAmount,
      extra: existing != null
          ? null
          : StatefulBuilder(
              builder: (context, setLocal) => FormColumnWidget(
                label: 'Person',
                isRequired: true,
                child: CustomSearchableDropdownWidget<LookupItem>(
                  items: cubit.users.where((u) => u.id != me).toList(),
                  selectedItem: person,
                  focusNode: focus,
                  itemBuilder: (u) => Padding(padding: const EdgeInsets.all(AppSpacing.sm), child: Text(u.name)),
                  titleBuilder: (u) => u.name,
                  searchStringBuilder: (u) => u.name,
                  onChanged: (u) => setLocal(() => person = u),
                ),
              ),
            ),
    );
    focus.dispose();
    if (result == null || person == null) return;
    await cubit.setPersonLimit(person!.id, result.amount);
  }

  Future<void> _remove(PersonLimit limit) async {
    final ok = await showDeleteConfirmationDialog(context, 'Remove the limit for ${limit.userName}? They go back to the default limit.',
        mode: DeleteDialogMode.delete);
    if ((ok?.confirmed ?? false) && mounted) await context.read<ImprestPolicyCubit>().removePersonLimit(limit);
  }

  Widget _amountField(String label, String id, TextEditingController c, int i, {bool whole = false, bool enabled = true}) =>
      FormColumnWidget(
        label: label,
        isRequired: true,
        child: withSemanticsId(
          id,
          CustomTextField(
            controller: c,
            focusNode: _focus[i],
            enabled: enabled,
            autoFocus: i == 0 && enabled,
            textAlign: TextAlign.right,
            keyboardType: TextInputType.numberWithOptions(decimal: !whole),
            inputFormatters: amountInputFormatters(decimals: whole ? 0 : 2),
            onFieldSubmitted: (_) => _focus[i + 1].requestFocus(),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestPolicyCubit>();
    final canEdit = cubit.canEdit;
    return ImprestPage(
      title: 'Spending Policy',
      semanticsId: ImprestIds.policyForm,
      groupedShortcuts: canEdit ? ImprestPage.altShortcut(LogicalKeyboardKey.keyS, _save) : const {},
      body: BlocConsumer<ImprestPolicyCubit, ImprestPolicyState>(
        listener: (context, state) {
          if (state is PolicySaveSuccess) showImprestSuccess(context, state.message);
          if (state is PolicySaveFailure) showImprestFailure(context, state.failure);
        },
        builder: (context, state) {
          if (state is PolicyLoadFailure) {
            return CustomErrorWidget(message: state.failure.message, errorType: state.failure.reason, onRetry: cubit.load);
          }
          final policy = cubit.policy;
          if (policy == null) return const Center(child: CircularProgressIndicator());
          _fill(policy);
          final busy = state is PolicySaving;
          String m(double v) => ImprestFormat.money(v, precision: policy.decimalPrecision);
          return ResponsiveFormCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Limits', style: Theme.of(context).textTheme.titleSmall),
                ResponsiveFormSection(fields: [
                  FormSectionField(
                      span: FormFieldSpan.quarter,
                      child: _amountField('Per-expense limit', ImprestIds.policyPerExpense, _perExpense, 0, enabled: canEdit)),
                  FormSectionField(
                      span: FormFieldSpan.quarter,
                      child: _amountField('Default person limit', ImprestIds.policyPerPerson, _perPerson, 1, enabled: canEdit)),
                  FormSectionField(
                      span: FormFieldSpan.quarter,
                      child: _amountField('Low cash alert (%)', ImprestIds.policyLowCash, _lowCash, 2, whole: true, enabled: canEdit)),
                  FormSectionField(
                      span: FormFieldSpan.quarter,
                      child: _amountField('Settle within (days)', ImprestIds.policyDueDays, _dueDays, 3, whole: true, enabled: canEdit)),
                ]),
                withSemanticsId(
                  ImprestIds.policyFullCycle,
                  FormCheckboxRow(
                    label: 'Require all requests settled before a Regular refill',
                    value: _fullCycle,
                    focusNode: _focus[4],
                    onChanged: canEdit ? (v) => setState(() => _fullCycle = v ?? false) : null,
                    onFieldSubmitted: () => _focus[5].requestFocus(),
                  ),
                ),
                Text(
                  'Last changed ${ImprestFormat.dateTime(policy.updatedAt)}. Alerts only warn; they never block a payment.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (canEdit) ...[
                  const Gap(AppSpacing.md),
                  ResponsiveFormActionBar(actions: [
                    withSemanticsId(
                      ImprestIds.policySave,
                      Tooltip(
                        message: 'Save policy (Alt + S)',
                        child: AppPrimaryButton(label: 'Save policy', focusNode: _focus[5], onPressed: busy ? null : _save),
                      ),
                    ),
                  ]),
                ],
                const Divider(height: AppSpacing.xxl),
                Row(children: [
                  Expanded(child: Text('Person limits', style: Theme.of(context).textTheme.titleSmall)),
                  if (canEdit)
                    withSemanticsId(
                      ImprestIds.policyAddLimit,
                      AppOutlinedButton(label: 'Add person limit', onPressed: busy ? null : _addOrEdit),
                    ),
                ]),
                const Gap(AppSpacing.sm),
                if (policy.personLimits.isEmpty)
                  Text('Everyone uses the default limit of ${m(policy.defaultPersonLimit)}.')
                else
                  for (final l in policy.personLimits)
                    ListTile(
                      dense: true,
                      title: Text(l.userName),
                      subtitle: Text('Set ${ImprestFormat.dateTime(l.setAt)}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(m(l.limitAmount), style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (canEdit) ...[
                          IconButton(
                            tooltip: 'Change limit',
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            onPressed: busy ? null : () => _addOrEdit(existing: l),
                          ),
                          IconButton(
                            tooltip: 'Remove limit',
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: busy ? null : () => _remove(l),
                          ),
                        ],
                      ]),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
