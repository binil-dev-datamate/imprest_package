import 'package:flutter/material.dart';
import 'package:imprest_cash/core/design/app_layout.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/shared/components/report_table_container.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Column definition for [ImprestTable].
class ImprestColumn<T> {
  const ImprestColumn(this.label, this.cell, {this.flex = 2, this.numeric = false});

  final String label;
  final Widget Function(T row) cell;
  final int flex;
  final bool numeric;
}

/// Read-only table with a sticky header, used by Imprest lists and reports.
/// Rows open with a tap or Enter when [onOpen] is set.
class ImprestTable<T> extends StatefulWidget {
  const ImprestTable({
    super.key,
    required this.columns,
    required this.rows,
    this.onOpen,
    this.rowId,
    this.footer,
  });

  final List<ImprestColumn<T>> columns;
  final List<T> rows;
  final ValueChanged<T>? onOpen;
  final String Function(T row)? rowId;
  final Widget? footer;

  @override
  State<ImprestTable<T>> createState() => _ImprestTableState<T>();
}

class _ImprestTableState<T> extends State<ImprestTable<T>> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _cells(List<Widget> children) => Row(
        children: [
          for (var i = 0; i < widget.columns.length; i++)
            Expanded(
              flex: widget.columns[i].flex,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Align(
                  alignment: widget.columns[i].numeric ? Alignment.centerRight : Alignment.centerLeft,
                  child: children[i],
                ),
              ),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final header = Container(
      height: AppLayout.reportRowHeight,
      color: AppColors.appThemeColorLight.withValues(alpha: 0.08),
      child: _cells([
        for (final c in widget.columns)
          Text(c.label, style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
      ]),
    );
    return ReportTableContainer(
      scrollController: _scroll,
      header: header,
      footer: widget.footer,
      child: ListView.separated(
        controller: _scroll,
        itemCount: widget.rows.length,
        separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.borderColorGrey),
        itemBuilder: (context, index) {
          final row = widget.rows[index];
          final content = SizedBox(
            height: AppLayout.reportRowHeight + 4,
            child: _cells([for (final c in widget.columns) DefaultTextStyle.merge(style: theme.textTheme.bodySmall, child: c.cell(row))]),
          );
          final tile = widget.onOpen == null
              ? content
              : InkWell(onTap: () => widget.onOpen!(row), focusColor: AppColors.appThemeColorLight.withValues(alpha: 0.12), child: content);
          return withSemanticsId(widget.rowId?.call(row), tile);
        },
      ),
    );
  }
}
