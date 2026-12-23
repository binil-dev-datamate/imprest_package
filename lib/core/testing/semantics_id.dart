import 'package:flutter/widgets.dart';

/// Wraps [child] with [Semantics.identifier] when [id] is non-null.
///
/// When [id] is null the child is returned unchanged so existing call sites
/// keep today's behavior, focus, and layout.
Widget withSemanticsId(String? id, Widget child) {
  if (id == null) return child;
  return Semantics(
    identifier: id,
    child: child,
  );
}
