/// Shared scaffold for all report screens.
///
/// Usage:
/// ```dart
/// ReportScaffold(
///   title: 'Trial Balance',
///   actions: [...],
///   filterBar: MyFilterBarWidget(),
///   body: MyTableWidget(),
///   footer: MySummaryBar(),
/// )
/// ```
///
/// Layout skeleton (top→bottom):
///   AppBar
///   Padding(filterBarPadding) → filterBar
///   AppGap.v12
///   Expanded → ConstrainedBox(maxContentWidth) → Align(topCenter) → body
///   AppGap.v8
///   footer (optional)
library report_scaffold;

import 'package:imprest_cash/core/design/app_breakpoints.dart';
import 'package:imprest_cash/core/design/app_gaps.dart';
import 'package:imprest_cash/core/design/app_layout.dart';
import 'package:flutter/material.dart';

class ReportScaffold extends StatelessWidget {
  const ReportScaffold({
    super.key,
    required this.appBar,
    required this.filterBar,
    required this.body,
    this.footer,
    this.maxContentWidth = AppLayout.maxContentWidth,
    this.shortcuts,
    this.groupedShortcuts,
  });

  /// Pre-built [PreferredSizeWidget] app bar (e.g. [AppCustomAppbar]).
  final PreferredSizeWidget appBar;

  /// The filter-bar widget. The scaffold adds [AppInsets.filterBarPadding] around it.
  final Widget filterBar;

  /// The main table/content area. Placed in an [Expanded] block.
  final Widget body;

  /// Optional summary / total footer row placed below the [Expanded] body.
  final Widget? footer;

  /// Max content width before centring on ultra-wide screens.
  final double maxContentWidth;

  // These are intentionally nullable and ignored here — the caller (view)
  // wraps in EscapePoppableWrapperV2 before constructing ReportScaffold.
  final Map<dynamic, dynamic>? shortcuts;
  final dynamic groupedShortcuts;

  @override
  Widget build(BuildContext context) {
    final hPad = AppBreakpoints.screenHPadOf(context);

    return Scaffold(
      appBar: appBar,
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: hPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: filterBar,
            ),
            AppGap.v4,
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxContentWidth),
                  child: body,
                ),
              ),
            ),
            if (footer != null) ...[
              AppGap.v8,
              Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxContentWidth),
                  child: footer!,
                ),
              ),
            ],
            AppGap.v8,
          ],
        ),
      ),
    );
  }
}
