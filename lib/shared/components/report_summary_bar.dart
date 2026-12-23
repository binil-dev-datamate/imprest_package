/// A styled summary / totals bar placed at the bottom of a report table.
///
/// Renders a top-border divider + a [Row] of labelled amount cells.
/// Each cell is a [ReportSummaryCell].
///
/// Usage:
/// ```dart
/// ReportSummaryBar(
///   cells: [
///     ReportSummaryCell(label: 'Total Debit', value: '1,23,456.78', flex: 3),
///     ReportSummaryCell(label: 'Total Credit', value: '1,23,456.78', flex: 2, textAlign: TextAlign.right),
///   ],
/// )
/// ```
library report_summary_bar;

import 'package:imprest_cash/core/design/app_insets.dart';
import 'package:imprest_cash/shared/helpers/ui_helpers.dart';
import 'package:flutter/material.dart';

class ReportSummaryBar extends StatelessWidget {
  const ReportSummaryBar({
    super.key,
    required this.cells,
  });

  final List<ReportSummaryCell> cells;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UiHelpers.horizontalDivider(),
        Padding(
          padding: AppInsets.summaryRowPadding,
          child: Row(
            children: cells
                .map(
                  (c) => Expanded(
                    flex: c.flex,
                    child: Text(
                      c.value,
                      style: UiHelpers.reportScheduleHeadStyle(context),
                      textAlign: c.textAlign,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

/// A single cell in a [ReportSummaryBar].
class ReportSummaryCell {
  const ReportSummaryCell({
    required this.value,
    this.flex = 1,
    this.textAlign = TextAlign.start,
  });

  /// The formatted amount or label string.
  final String value;

  /// Flex weight for this cell's [Expanded] widget.
  final int flex;

  /// Text alignment within the cell.
  final TextAlign textAlign;
}
