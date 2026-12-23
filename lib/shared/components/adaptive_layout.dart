import 'package:imprest_cash/core/design/app_breakpoints.dart';
import 'package:flutter/widgets.dart';

/// Builds a layout from the [LayoutSizeClass] of the width its parent grants,
/// so screens switch layouts without calling [LayoutBuilder] or comparing
/// widths themselves. Breakpoints live in [LayoutSizeClass.forWidth].
///
/// Driven by the parent's constraints (never [MediaQuery]), so it also adapts
/// inside dialogs, split panes and side panels.
///
/// ```dart
/// // Two layouts: stacked when compact, side by side otherwise.
/// AdaptiveLayout.split(
///   compact: (context) => _stacked(),
///   regular: (context) => _sideBySide(),
/// )
///
/// // Full control (size class plus the raw constraints).
/// AdaptiveLayout(
///   builder: (context, sizeClass, constraints) => ...,
/// )
/// ```
class AdaptiveLayout extends StatelessWidget {
  const AdaptiveLayout({super.key, required this.builder});

  /// Uses [compact] below the compact breakpoint and [regular] for the
  /// regular and wide size classes.
  AdaptiveLayout.split({
    super.key,
    required WidgetBuilder compact,
    required WidgetBuilder regular,
  }) : builder = ((context, sizeClass, _) => sizeClass.isCompact ? compact(context) : regular(context));

  final Widget Function(BuildContext context, LayoutSizeClass sizeClass, BoxConstraints constraints) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => builder(
        context,
        LayoutSizeClass.forWidth(constraints.maxWidth),
        constraints,
      ),
    );
  }
}
