/// Named [EdgeInsets] tokens.
///
/// Ownership rule: the PARENT controls gaps between its children;
/// the CHILD controls only its own internal padding.
/// These tokens encode both kinds — use the name that matches the role.
library app_insets;

import 'package:flutter/widgets.dart';

/// [AppInsets] — const EdgeInsets for common layout roles.
abstract final class AppInsets {
  AppInsets._();

  // ── Screen / scaffold ───────────────────────────────────────────────────

  /// Horizontal padding applied to the top-level screen body.
  /// Vertical padding is 0 — sections own their own top/bottom spacing.
  static const EdgeInsets screenPadding =
      EdgeInsets.symmetric(horizontal: 16, vertical: 0);

  // ── Cards / containers ──────────────────────────────────────────────────

  /// Padding inside a card or elevated surface.
  static const EdgeInsets cardPadding = EdgeInsets.all(16);

  /// Padding inside a report section (sub-card or grouped block).
  static const EdgeInsets sectionPadding =
      EdgeInsets.symmetric(horizontal: 16, vertical: 12);

  // ── Filter bar ──────────────────────────────────────────────────────────

  /// Padding that wraps the filter bar row.
  static const EdgeInsets filterBarPadding =
      EdgeInsets.symmetric(horizontal: 16, vertical: 12);

  /// Padding for a filter chip/button (e.g. CustomDateRangeView).
  static const EdgeInsets filterChipPadding =
      EdgeInsets.symmetric(horizontal: 12, vertical: 8);

  // ── Table ───────────────────────────────────────────────────────────────

  /// Padding for a table header or body cell.
  static const EdgeInsets tableCellPadding =
      EdgeInsets.symmetric(horizontal: 16, vertical: 6);

  /// Padding for the summary/total footer row.
  static const EdgeInsets summaryRowPadding =
      EdgeInsets.symmetric(horizontal: 16, vertical: 8);

  // ── Dialogs ────────────────────────────────────────────────────────────

  /// Padding inside a dialog content area.
  static const EdgeInsets dialogPadding = EdgeInsets.all(24);
}
