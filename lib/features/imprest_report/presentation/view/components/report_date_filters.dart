import 'package:flutter/material.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/shared/widgets/custom_date_input.dart';
import 'package:imprest_cash/shared/widgets/form_row.dart';

/// From/To date inputs for Imprest report filter bars.
class ReportDateFilters extends StatefulWidget {
  const ReportDateFilters({super.key, required this.from, required this.to, required this.onChanged});

  final DateTime? from;
  final DateTime? to;
  final void Function(DateTime? from, DateTime? to) onChanged;

  @override
  State<ReportDateFilters> createState() => _ReportDateFiltersState();
}

class _ReportDateFiltersState extends State<ReportDateFilters> {
  final _fromFocus = FocusNode();
  final _toFocus = FocusNode();
  late DateTime? _from = widget.from;
  late DateTime? _to = widget.to;

  @override
  void dispose() {
    _fromFocus.dispose();
    _toFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final first = DateTime(today.year - 3);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 230,
        child: FormRowWidget(
          label: 'From',
          labelWidth: 44,
          verticalPadding: 0,
          child: withSemanticsId(
            ImprestIds.reportFromDate,
            CustomDateInput(
              initialDate: _from,
              firstDate: first,
              lastDate: today,
              focusNode: _fromFocus,
              dateUnselectedLabel: 'Any',
              onDateSelected: (d) {
                _from = d;
                widget.onChanged(_from, _to);
                _toFocus.requestFocus();
              },
              onInvalidDate: (_, __) {},
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      SizedBox(
        width: 230,
        child: FormRowWidget(
          label: 'To',
          labelWidth: 30,
          verticalPadding: 0,
          child: withSemanticsId(
            ImprestIds.reportToDate,
            CustomDateInput(
              initialDate: _to,
              firstDate: first,
              lastDate: today,
              focusNode: _toFocus,
              dateUnselectedLabel: 'Any',
              onDateSelected: (d) {
                _to = d;
                widget.onChanged(_from, _to);
              },
              onInvalidDate: (_, __) {},
            ),
          ),
        ),
      ),
    ]);
  }
}
