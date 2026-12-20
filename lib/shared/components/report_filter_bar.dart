/// A [Wrap]-based filter bar for report screens.
///
/// Reflows automatically when the window is narrow or the browser
/// zoom level is high (> 100%).
///
/// Usage:
/// ```dart
/// ReportFilterBar(
///   children: [
///     _buildBranchDropdown(),
///     _buildDateRangePicker(),
///     _buildRetrieveButton(),
///   ],
/// )
/// ```
library report_filter_bar;

import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:flutter/material.dart';

class ReportFilterBar extends StatelessWidget {
  const ReportFilterBar({
    super.key,
    required this.children,
    this.spacing = AppSpacing.sm,
    this.runSpacing = AppSpacing.sm,
  });

  /// Filter controls to lay out. Each child sizes itself; the [Wrap]
  /// reflowing them on overflow.
  final List<Widget> children;

  /// Horizontal spacing between controls in the same run.
  final double spacing;

  /// Vertical spacing between wrapped runs.
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }
}
