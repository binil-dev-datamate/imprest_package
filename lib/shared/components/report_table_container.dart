/// A card/bordered container for report tables.
///
/// Provides:
/// - Card-style white background with shadow.
/// - A single vertical [Scrollbar] with [thumbVisibility: true] for desktop web.
/// - An explicit [ScrollController] passed to the inner [ListView] so the
///   scrollbar and the list are in sync.
/// - Sticky-header support: pass [header] separately; it is placed outside the
///   scrollable so it never scrolls away.
/// - [SelectionArea] wrapping the scrollable list so amounts are copy-pasteable.
///
/// Usage:
/// ```dart
/// ReportTableContainer(
///   scrollController: _scrollController,
///   header: TrialBalanceHeadingWidget(),
///   child: ListView.builder(
///     controller: _scrollController,
///     ...
///   ),
/// )
/// ```
library report_table_container;

import 'package:flutter/material.dart';

class ReportTableContainer extends StatelessWidget {
  const ReportTableContainer({
    super.key,
    required this.scrollController,
    required this.child,
    this.header,
    this.footer,
  });

  /// Must be the same controller passed to the scrollable [child].
  final ScrollController scrollController;

  /// Sticky header placed above the scrollable area (never scrolls).
  final Widget? header;

  /// The scrollable body — typically a [ListView] or [CustomScrollView].
  /// Pass [scrollController] to it.
  final Widget child;

  /// Optional pinned footer (e.g. totals row) below the scrollable area.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 1,
            spreadRadius: 1,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          if (header != null) header!,
          Expanded(
            child: Scrollbar(
              controller: scrollController,
              thumbVisibility: true,
              child: SelectionArea(
                child: child,
              ),
            ),
          ),
          if (footer != null) footer!,
        ],
      ),
    );
  }
}
