/// Breakpoints and responsive helpers for Flutter Web desktop-first layouts.
///
/// Usage:
/// ```dart
/// // Screen-edge padding from the window width.
/// Padding(padding: EdgeInsets.symmetric(horizontal: AppBreakpoints.screenHPadOf(context)))
///
/// // Layout switches from the width the parent grants (see AdaptiveLayout).
/// final sizeClass = LayoutSizeClass.forWidth(constraints.maxWidth);
/// ```
library app_breakpoints;

import 'package:imprest_cash/core/design/app_layout.dart';
import 'package:flutter/widgets.dart';

/// Size class of the area a layout is given (not necessarily the window).
///
/// Use it for whole-layout switches such as stacking side-by-side panes. A
/// component that only needs to know whether its own content fits should
/// measure that content instead (e.g. pagination tiers).
enum LayoutSizeClass {
  /// Below [AppLayout.compactLayoutMaxWidth]: stack panes, drop secondary panels.
  compact,

  /// From [AppLayout.compactLayoutMaxWidth] up to [AppBreakpoints.medium].
  regular,

  /// [AppBreakpoints.medium] and wider.
  wide;

  static LayoutSizeClass forWidth(double width) {
    if (!width.isFinite) return LayoutSizeClass.wide;
    if (width < AppLayout.compactLayoutMaxWidth) return LayoutSizeClass.compact;
    if (width < AppBreakpoints.medium) return LayoutSizeClass.regular;
    return LayoutSizeClass.wide;
  }

  bool get isCompact => this == LayoutSizeClass.compact;
}

/// Named viewport width breakpoints (logical pixels).
abstract final class AppBreakpoints {
  AppBreakpoints._();

  /// Compact — below 1024 px (small laptop / tablet in landscape).
  static const double compact = 1024;

  /// Medium — 1024 to 1439 px (standard laptop).
  static const double medium = 1440;

  /// Large — 1440 to 1919 px (large laptop / external monitor).
  static const double large = 1920;

  // xlarge — 1920 px and above (wide desktop / dual monitor).

  /// Returns the appropriate horizontal screen-edge padding for [width].
  /// compact < 1024 → 16, medium 1024–1439 → 20, large 1440–1919 → 24, xlarge ≥ 1920 → 32.
  static double screenHPad(double width) {
    if (width < compact) return 16;
    if (width < medium) return 20;
    if (width < large) return 24;
    return 32;
  }

  /// Convenience: reads [MediaQuery] and returns screen horizontal padding.
  static double screenHPadOf(BuildContext context) =>
      screenHPad(MediaQuery.sizeOf(context).width);
}
