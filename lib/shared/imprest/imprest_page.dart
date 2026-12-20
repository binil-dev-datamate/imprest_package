import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/session/host_session.dart';
import 'package:imprest_cash/shared/widgets/appbar.dart';
import 'package:imprest_cash/shared/wrappers/escape_pop_wrapper_v2.dart';

/// Page shell for Imprest screens: Esc to go back, the session label in
/// the app bar and an automation id on the body. Screens pass only content.
class ImprestPage extends StatelessWidget {
  const ImprestPage({
    super.key,
    required this.title,
    required this.body,
    required this.semanticsId,
    this.actions,
    this.groupedShortcuts = const {},
    this.shortcuts = const {},
  });

  final String title;
  final Widget body;
  final String semanticsId;
  final List<Widget>? actions;
  final Map<GroupedKey, VoidCallback> groupedShortcuts;
  final Map<LogicalKeyboardKey, VoidCallback> shortcuts;

  /// Alt + [key] on either Alt key (Alt + S saves on every Imprest form).
  static Map<GroupedKey, VoidCallback> altShortcut(LogicalKeyboardKey key, VoidCallback action) => {
        GroupedKey(firstKey: LogicalKeyboardKey.altLeft, secondKey: key): action,
        GroupedKey(firstKey: LogicalKeyboardKey.altRight, secondKey: key): action,
      };

  @override
  Widget build(BuildContext context) {
    final sessionStore = GetIt.I<HostSessionStore>();
    return EscapePoppableWrapperV2(
      groupedShortcuts: groupedShortcuts,
      shortcuts: shortcuts,
      child: ListenableBuilder(
        listenable: sessionStore,
        builder: (context, _) => Scaffold(
          backgroundColor: Colors.white,
          appBar: AppCustomAppbar(title: title, actions: actions, sessionLabel: sessionStore.sessionLabel),
          body: withSemanticsId(semanticsId, Semantics(container: true, label: title, child: body)),
        ),
      ),
    );
  }
}
