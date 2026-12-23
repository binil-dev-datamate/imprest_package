// Copied from accounting_package lib/shared/widgets/dropdown/dropdown_keys.dart.
import 'package:flutter/services.dart';

/// Keyboard rules shared by the searchable dropdowns.
abstract final class DropdownKeys {
  /// Whether [event] opens a closed dropdown's list: Ctrl+Down or Alt+Down.
  ///
  /// Plain Down is not an open key, so it moves focus to the next field instead.
  static bool opensList(KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.arrowDown) return false;
    final keyboard = HardwareKeyboard.instance;
    return (keyboard.isControlPressed || keyboard.isAltPressed) && !keyboard.isShiftPressed && !keyboard.isMetaPressed;
  }
}
