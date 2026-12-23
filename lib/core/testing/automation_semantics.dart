import 'package:flutter/semantics.dart';

/// Keeps the semantics tree switched on for the app's lifetime, in every build.
///
/// On Flutter web the semantics DOM (accessible names, roles and the
/// `flt-semantics-identifier` automation ids) only exists while semantics are
/// enabled. Keeping it on means screen readers, browser tooling and UI
/// automation always see the same tree, with no separate automation build.
SemanticsHandle? _semanticsHandle;

void enableAppSemantics() {
  _semanticsHandle ??= SemanticsBinding.instance.ensureSemantics();
}
