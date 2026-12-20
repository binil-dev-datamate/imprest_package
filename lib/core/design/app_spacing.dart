/// Design-token scale — 4-px base grid.
/// Every spacing value in this codebase should be a multiple of 4.
/// Use these constants instead of magic numbers.
library app_spacing;

/// [AppSpacing] — raw numeric spacing tokens.
abstract final class AppSpacing {
  AppSpacing._();

  /// 2 px — micro gap (e.g. icon-to-label in a tight chip).
  static const double xxs = 2;

  /// 4 px — extra-small gap (e.g. between icon and inline text).
  static const double xs = 4;

  /// 8 px — small gap (default intra-group gap; Wrap spacing).
  static const double sm = 8;

  /// 12 px — medium gap (between filter controls; card inner padding).
  static const double md = 12;

  /// 16 px — large gap (screen-edge horizontal padding; section gap).
  static const double lg = 16;

  /// 24 px — extra-large gap (between major sections).
  static const double xl = 24;

  /// 32 px — double-extra-large gap (dialog internal padding; hero spacing).
  static const double xxl = 32;
}
