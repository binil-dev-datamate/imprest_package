import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_lookup/data/entities/lookup_item.dart';
import 'package:imprest_cash/features/imprest_request/data/model/api/request_requests.dart';
import 'package:imprest_cash/features/imprest_request/presentation/view_model/imprest_request_cubit.dart';
import 'package:imprest_cash/shared/components/responsive_form_card.dart';
import 'package:imprest_cash/shared/components/responsive_form_section.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_layout.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:imprest_cash/shared/widgets/dropdown/custom_searchable_dropdown.dart';
import 'package:imprest_cash/shared/widgets/form_row.dart';
import 'package:imprest_cash/shared/widgets/textfield.dart';

/// Ask for cash (IMP-04). The server checks the person limit and pending dues.
class NewRequestView extends StatelessWidget {
  const NewRequestView({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => getIt<ImprestRequestCubit>()..loadNewForm(), child: const _NewRequestForm());
}

class _NewRequestForm extends StatefulWidget {
  const _NewRequestForm();

  @override
  State<_NewRequestForm> createState() => _NewRequestFormState();
}

class _NewRequestFormState extends State<_NewRequestForm> {
  final _amount = TextEditingController();
  final _purpose = TextEditingController();
  final _place = TextEditingController();
  final _amountFocus = FocusNode();
  final _purposeFocus = FocusNode();
  final _departmentFocus = FocusNode();
  final _placeFocus = FocusNode();
  final _saveFocus = FocusNode();
  LookupItem? _department;

  @override
  void dispose() {
    for (final c in [_amount, _purpose, _place]) {
      c.dispose();
    }
    for (final f in [_amountFocus, _purposeFocus, _departmentFocus, _placeFocus, _saveFocus]) {
      f.dispose();
    }
    super.dispose();
  }

  void _save() => context.read<ImprestRequestCubit>().create(CreateRequestReq(
        amount: parseAmount(_amount.text) ?? 0,
        purpose: _purpose.text,
        departmentCostCentreId: _department?.id ?? 0,
        place: _place.text,
      ));

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestRequestCubit>();
    return ImprestPage(
      title: 'Ask for Cash',
      semanticsId: ImprestIds.requestNewForm,
      groupedShortcuts: ImprestPage.altShortcut(LogicalKeyboardKey.keyS, _save),
      body: BlocConsumer<ImprestRequestCubit, ImprestRequestState>(
        listener: (context, state) {
          if (state is RequestActionFailure) showImprestFailure(context, state.failure);
          if (state is RequestActionSuccess) {
            showImprestSuccess(context, state.message);
            context.pushReplacement(ImprestRoutes.requestDetail(state.request.id));
          }
        },
        buildWhen: (_, s) => s is RequestLookupStates || s is RequestActionStates,
        builder: (context, state) {
          if (state is RequestLookupsFailure) {
            return CustomErrorWidget(message: state.failure.message, errorType: state.failure.reason, onRetry: cubit.loadNewForm);
          }
          if (state is RequestLookupsLoading || state is RequestInitial) return const Center(child: CircularProgressIndicator());
          final busy = state is RequestActionInProgress;
          return ResponsiveFormCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ImprestSectionTitle('Cash request',
                    subtitle: 'Ask for cash in advance. You submit the bills and return any unused cash afterwards.'),
                ImprestGaps.titleToBody,
                ResponsiveFormSection(fields: [
                  FormSectionField(
                    span: FormFieldSpan.third,
                    child: FormColumnWidget(
                      label: 'Amount',
                      isRequired: true,
                      child: withSemanticsId(
                        ImprestIds.requestAmount,
                        CustomTextField(
                          controller: _amount,
                          focusNode: _amountFocus,
                          autoFocus: true,
                          textAlign: TextAlign.right,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: amountInputFormatters(),
                          onFieldSubmitted: (_) => _departmentFocus.requestFocus(),
                        ),
                      ),
                    ),
                  ),
                  FormSectionField(
                    span: FormFieldSpan.third,
                    child: ImprestFieldWithHint(
                      hint: 'Cost centre the cash is spent for.',
                      field: FormColumnWidget(
                        label: 'Department',
                        isRequired: true,
                        child: withSemanticsId(
                          ImprestIds.requestDepartment,
                          CustomSearchableDropdownWidget<LookupItem>(
                            items: cubit.departments,
                            selectedItem: _department,
                            focusNode: _departmentFocus,
                            hint: 'Choose',
                            itemBuilder: (d) => Padding(padding: const EdgeInsets.all(AppSpacing.sm), child: Text(d.name)),
                            titleBuilder: (d) => d.name,
                            searchStringBuilder: (d) => d.name,
                            onChanged: (d) {
                              setState(() => _department = d);
                              _placeFocus.requestFocus();
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  FormSectionField(
                    span: FormFieldSpan.third,
                    child: ImprestFieldWithHint(
                      hint: 'Optional. Where the cash will be spent.',
                      field: FormColumnWidget(
                        label: 'Place',
                        child: withSemanticsId(
                          ImprestIds.requestPlace,
                          CustomTextField(
                              controller: _place, focusNode: _placeFocus, onFieldSubmitted: (_) => _purposeFocus.requestFocus()),
                        ),
                      ),
                    ),
                  ),
                  FormSectionField(
                    child: FormColumnWidget(
                      label: 'Purpose',
                      isRequired: true,
                      child: withSemanticsId(
                        ImprestIds.requestPurpose,
                        CustomTextField(
                          controller: _purpose,
                          focusNode: _purposeFocus,
                          maxLines: 2,
                          onFieldSubmitted: (_) => _saveFocus.requestFocus(),
                        ),
                      ),
                    ),
                  ),
                ]),
                ImprestGaps.section,
                const ImprestInfoNote(
                    'Your person limit and any pending dues are checked when you send. You cannot get new cash while you owe dues.'),
                ImprestGaps.section,
                ResponsiveFormActionBar(actions: [
                  withSemanticsId(
                    ImprestIds.requestSave,
                    Tooltip(
                      message: 'Send request (Alt + S)',
                      child: AppPrimaryButton(label: 'Send request', focusNode: _saveFocus, onPressed: busy ? null : _save),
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
