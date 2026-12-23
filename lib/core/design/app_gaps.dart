/// Pre-built [SizedBox] gap helpers for use in [Column] and [Row] children.
///
/// Naming convention:
///   `h<n>` — horizontal gap of <n> px (use in [Row])
///   `v<n>` — vertical gap of <n> px (use in [Column])
library app_gaps;

import 'package:flutter/widgets.dart';

/// [AppGap] — const SizedBox helpers for horizontal and vertical gaps.
abstract final class AppGap {
  AppGap._();

  // ── Horizontal (Row) gaps ────────────────────────────────────────────────

  /// 4 px horizontal gap.
  static const Widget h4 = SizedBox(width: 4);

  /// 8 px horizontal gap.
  static const Widget h8 = SizedBox(width: 8);

  /// 12 px horizontal gap.
  static const Widget h12 = SizedBox(width: 12);

  /// 16 px horizontal gap.
  static const Widget h16 = SizedBox(width: 16);

  /// 24 px horizontal gap.
  static const Widget h24 = SizedBox(width: 24);

  // ── Vertical (Column) gaps ────────────────────────────────────────────────

  /// 4 px vertical gap.
  static const Widget v4 = SizedBox(height: 4);

  /// 8 px vertical gap.
  static const Widget v8 = SizedBox(height: 8);

  /// 12 px vertical gap.
  static const Widget v12 = SizedBox(height: 12);

  /// 16 px vertical gap.
  static const Widget v16 = SizedBox(height: 16);

  /// 24 px vertical gap.
  static const Widget v24 = SizedBox(height: 24);
}
