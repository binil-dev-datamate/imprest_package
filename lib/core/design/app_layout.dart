/// Layout constants for desktop-first ERP report screens.
library app_layout;

import 'package:flutter/material.dart';

/// [AppLayout] — sizing constants for report and scaffold components.
abstract final class AppLayout {
  AppLayout._();

  // ── Scaffold / AppBar ──────────────────────────────────────────────────

  /// Height of the application-wide AppBar.
  static const double appBarHeight = 60;

  /// Width of the expanded sidebar.
  static const double sidebarWidth = 240;

  /// Width of the collapsed/icon-only sidebar.
  static const double collapsedSidebarWidth = 56;

  // ── Report content ──────────────────────────────────────────────────────

  /// Maximum content width for a centred report table on ultra-wide screens.
  /// At ≥ 1920 px the table will not grow beyond this, keeping columns readable.
  /// Adjust here globally if the product decision changes.
  static const double maxContentWidth = 1600;

  /// Compact row height for report table rows (account / transaction lines).
  static const double reportRowHeight = 36;

  /// Height of the sticky table header row.
  static const double reportHeaderHeight = 38;

  /// Height of the summary / total footer row.
  static const double summaryBarHeight = 40;

  /// Minimum height of a tappable row action (keeps click targets comfortable).
  static const double rowActionMinHeight = 32;

  // ── Filter bar controls ────────────────────────────────────────────────

  /// Standard width for report filter dropdowns (view-mode, date-filter-type, etc.).
  static const double reportDropdownWidth = 190;

  /// Height for primary filter controls (dropdowns, date chip, Retrieve button).
  /// Aligns all controls in the filter bar to the same height.
  static const double filterControlHeight = 38;

  // ── Table typography ───────────────────────────────────────────────────

  /// Horizontal spacing between adjacent columns in a report table.
  static const double reportColumnSpacing = 16;

  // ── Density ───────────────────────────────────────────────────────────

  /// Use this [VisualDensity] for all report-specific widgets to keep
  /// the UI compact and data-dense on desktop.
  static const VisualDensity reportDensity = VisualDensity.compact;

  // ── Form cards & responsive sections ──────────────────────────────────

  /// Inner available width below which [ResponsiveFormSection] switches to
  /// its narrow (single-column stacked) layout.
  static const double formSectionNarrowMaxWidth = 520;

  /// Inner available width below which [ResponsiveFormSection] switches to
  /// its medium (up to 2-column) layout. At or above this width it uses the
  /// wide (full multi-column) layout.
  static const double formSectionMediumMaxWidth = 700;

  /// Maximum card width for compact entry screens (Login, Company & Branch Selection).
  static const double compactFormCardMaxWidth = 460;

  /// Maximum card width for standard master form screens (Narration, Payment Mode,
  /// Instrument, Book, Schedule). With 24 px horizontal padding on each side,
  /// inner width is 712 px (wide tier) on all desktop resolutions.
  static const double standardFormCardMaxWidth = 760;

  /// Default horizontal gutter between sibling fields in a form row.
  static const double formFieldHorizontalGap = 16;

  /// Default vertical gap between rows in a form section.
  static const double formFieldVerticalGap = 16;

  /// Maximum width for primary/secondary action buttons in master forms.
  static const double formActionButtonMaxWidth = 220;

  /// Maximum width for centered action buttons in compact entry cards (e.g. Login).
  static const double compactActionButtonMaxWidth = 260;

  /// Inner width below which multi-button [ResponsiveFormActionBar] stacks
  /// actions vertically instead of placing them side by side.
  static const double formActionStackThreshold = 320;

  /// Parent width below which [ResponsiveFormCard] compacts its outer horizontal
  /// viewport padding from `xl` (24 px) to `lg` (16 px).
  static const double formCardCompactOuterWidth = 600;

  /// Parent height below which [ResponsiveFormCard] compacts its outer vertical
  /// viewport padding from `xl` (24 px) to `lg` (16 px).
  static const double formCardCompactOuterHeight = 520;

  /// Maximum card width for settings-style forms that hold many option rows
  /// (e.g. BookKeeping Settings). Wider than [standardFormCardMaxWidth] so
  /// three-column dropdown rows stay usable.
  static const double settingsFormCardMaxWidth = 1000;

  // ── List screens & dashboard ──────────────────────────────────────────

  /// Content width below which screens switch to their compact layout:
  /// side-by-side panes stack (Company Details), the dashboard hides its
  /// content panel and gives the menu the full width.
  static const double compactLayoutMaxWidth = 900;

  /// Maximum content width for single-column master list screens (Accounts,
  /// Item Category, Financial Years) so rows do not stretch on wide monitors.
  static const double listContentMaxWidth = 1100;

  /// Maximum content width for compact list cards (e.g. Financial Years).
  static const double compactListContentMaxWidth = 760;

  /// Minimum width of a dashboard menu chip; the menu grid derives its column
  /// count from this so labels stay readable.
  static const double menuChipMinWidth = 180;

  /// Maximum number of chip columns in a dashboard menu section.
  static const int menuMaxColumns = 4;

  /// Lower and upper bounds for the dashboard menu panel width.
  static const double dashboardMenuMinWidth = 440;
  static const double dashboardMenuMaxWidth = 640;

  /// Fraction of the window width the dashboard menu panel prefers before
  /// clamping to [dashboardMenuMinWidth]..[dashboardMenuMaxWidth].
  static const double dashboardMenuWidthFactor = 1 / 3;

  /// Maximum width of the company / financial year / branch selector in the
  /// app bar, so long names truncate instead of overflowing.
  static const double appBarSelectionMaxWidth = 420;

  /// Gap between icon actions in the app bar (history, attachments, ...).
  static const double appBarIconGap = 4;

  /// Gap between text buttons in the app bar (Print, CSV, ...).
  static const double appBarButtonGap = 8;

  /// Gap between app bar groups: icons | buttons | company | close.
  static const double appBarGroupGap = 16;

  /// Footprint of an icon-only app bar action (icon button or icon-only
  /// voucher button).
  static const double appBarIconActionWidth = 40;

  /// Width the full company / branch selector needs before it is swapped for
  /// the compact chip (it can shrink to this and truncate names).
  static const double appBarSelectionMinWidth = 260;

  /// Footprint of the compact company chip.
  static const double appBarCompactSelectionWidth = 32;

  /// Content width below which voucher footers stack the narration above the
  /// save buttons.
  static const double voucherFooterStackMaxWidth = 700;

  /// Voucher header grid tiers: three per row from [voucherHeaderWideMinWidth],
  /// two per row from [voucherHeaderMediumMinWidth], otherwise one per row.
  static const double voucherHeaderWideMinWidth = 1100;
  static const double voucherHeaderMediumMinWidth = 640;
}
