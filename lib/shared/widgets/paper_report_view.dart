import 'package:imprest_cash/utils/extensions/context_extensions.dart';
import 'package:flutter/material.dart';

/// A reusable widget to render a "paper-like" report area
/// with configurable width and a consistent white background.
class PaperReportView extends StatelessWidget {
  /// The width of the paper. Defaults to [defaultPaperWidth],
  /// but can be overridden by providing a custom value.
  final double? width;

  /// The content to render inside the paper.
  final Widget child;

  final EdgeInsetsGeometry? padding;
  const PaperReportView({
    super.key,
    this.padding,
    this.width,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(0),
      width: width ?? context.width * .5,
      decoration: const BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(
          color: Colors.black12,
          blurRadius: 1,
          spreadRadius: 1,
          offset: Offset(0, 2),
        ),
      ]),
      child: child,
    );
  }
}
