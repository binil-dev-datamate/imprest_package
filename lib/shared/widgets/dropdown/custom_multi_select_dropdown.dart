// Copied from accounting_package lib/shared/widgets/dropdown/custom_multi_select_dropdown.dart;
// keep the two in step.
import 'dart:async';
import 'dart:math' as math;

import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/shared/widgets/dropdown/dropdown_keys.dart';
import 'package:imprest_cash/shared/widgets/snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

double _estimatePanelHeight({
  required int itemCount,
  required bool enableSearch,
  required double maxHeight,
  required double available,
}) {
  const rowHeight = 40.0;
  const searchHeight = 56.0;
  const footerHeight = 40.0;
  const selectAllHeight = 40.0;
  final content = (enableSearch ? searchHeight : 0) + selectAllHeight + itemCount * rowHeight + footerHeight;
  return math.min(maxHeight, math.min(available, content));
}

double _resolvePanelHeight({
  required double maxHeight,
  required double available,
  required int itemCount,
  required bool enableSearch,
}) {
  const minPanelHeight = 120.0;
  final estimated = _estimatePanelHeight(
    itemCount: itemCount,
    enableSearch: enableSearch,
    maxHeight: maxHeight,
    available: available,
  );
  final target = math.max(estimated, math.min(minPanelHeight, available));
  return math.min(maxHeight, math.min(available, target));
}

// --- _CustomMultiSelectSearchableDropdown (The List/Search View) ---

class _CustomMultiSelectSearchableDropdown<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(T item) itemBuilder;
  final String Function(T item) searchStringBuilder;
  final void Function(List<T> selectedItems) onItemsSelected;
  final void Function(List<T> selectedItems) onApply;
  final void Function(String text)? onFieldSubmitted;

  final VoidCallback onClose;
  final String searchHint;
  final EdgeInsetsGeometry? innerPadding;
  final Color selectedColor;
  final InputDecoration? searchInputDecoration;
  final TextStyle? hintTextStyle;
  final TextStyle? selectedItemTextStyle;
  final IconData searchIcon;
  final BorderRadius? borderRadius;
  final String? initialSearchText;
  final List<T> initialSelectedItems;
  final double maxHeight;
  final bool requireMinimumOneSelection;
  final bool enableSearch;
  final bool alwaysShowApply;

  const _CustomMultiSelectSearchableDropdown({
    required this.items,
    required this.itemBuilder,
    required this.onClose,
    required this.onApply,
    this.requireMinimumOneSelection = false,
    this.initialSearchText,
    this.initialSelectedItems = const [],
    required this.searchStringBuilder,
    required this.onItemsSelected,
    this.searchHint = 'Search...',
    this.selectedColor = Colors.blue,
    this.searchInputDecoration,
    this.hintTextStyle,
    this.innerPadding,
    this.selectedItemTextStyle,
    this.searchIcon = Icons.search,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.maxHeight = 300,
    this.onFieldSubmitted,
    this.enableSearch = true,
    this.alwaysShowApply = true,
  });

  @override
  State<_CustomMultiSelectSearchableDropdown<T>> createState() => _CustomMultiSelectSearchableDropdownState<T>();
}

class _CustomMultiSelectSearchableDropdownState<T> extends State<_CustomMultiSelectSearchableDropdown<T>> {
  final FocusNode searchFocusNode = FocusNode();
  final FocusNode listFocusNode = FocusNode();
  final TextEditingController searchController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  List<T> filteredItems = [];
  Set<T> selectedItems = {};
  final Map<int, GlobalKey> itemKeys = {};

  /// 0 = Select All row; 1..n = filtered items. -1 = no highlight yet.
  int highlightedIndex = -1;

  int get _listItemCount => filteredItems.length + 1;

  @override
  void initState() {
    super.initState();
    filteredItems = List.from(widget.items);
    selectedItems = Set.from(widget.initialSelectedItems);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.enableSearch) {
        searchFocusNode.requestFocus();
        if (widget.initialSearchText != null) {
          searchController.text = widget.initialSearchText!;
          filterItems(widget.initialSearchText!);
        }
      } else {
        _focusList(initialHighlight: 0);
      }
    });
  }

  @override
  void dispose() {
    searchFocusNode.dispose();
    listFocusNode.dispose();
    searchController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void filterItems(String query) {
    setState(() {
      filteredItems = widget.items.where((item) {
        final searchString = widget.searchStringBuilder(item).toLowerCase();
        return searchString.contains(query.toLowerCase());
      }).toList();
      itemKeys.clear();
      if (highlightedIndex >= _listItemCount) {
        highlightedIndex = _listItemCount > 0 ? _listItemCount - 1 : -1;
      }
    });
  }

  bool get _areAllFilteredSelected => filteredItems.isNotEmpty && filteredItems.every((item) => selectedItems.contains(item));

  void _toggleSelectAll() {
    setState(() {
      if (_areAllFilteredSelected) {
        selectedItems.removeAll(filteredItems);
        if (widget.requireMinimumOneSelection && selectedItems.isEmpty && filteredItems.isNotEmpty) {
          selectedItems.add(filteredItems.first);
        }
      } else {
        selectedItems.addAll(filteredItems);
      }
    });
  }

  void toggleItemSelection(T item) {
    setState(() {
      if (selectedItems.contains(item)) {
        if (widget.requireMinimumOneSelection && selectedItems.length == 1) {
          showCustomSnackBar(
            context: context,
            message: 'At least one item must remain selected.',
            type: SnackBarType.alert,
          );
          return;
        }
        selectedItems.remove(item);
      } else {
        selectedItems.add(item);
      }
    });
  }

  void handleApply() {
    widget.onApply(selectedItems.toList());
  }

  void _focusList({int initialHighlight = 0}) {
    setState(() {
      highlightedIndex = _listItemCount == 0 ? -1 : initialHighlight.clamp(0, _listItemCount - 1);
    });
    listFocusNode.requestFocus();
    _scrollHighlightedIntoView();
  }

  void _moveHighlight(int delta) {
    if (_listItemCount == 0) return;
    setState(() {
      if (highlightedIndex < 0) {
        highlightedIndex = delta > 0 ? 0 : _listItemCount - 1;
      } else {
        highlightedIndex = (highlightedIndex + delta).clamp(0, _listItemCount - 1);
      }
    });
    _scrollHighlightedIntoView();
  }

  void _toggleHighlighted() {
    if (highlightedIndex < 0 || highlightedIndex >= _listItemCount) return;
    if (highlightedIndex == 0) {
      _toggleSelectAll();
      return;
    }
    toggleItemSelection(filteredItems[highlightedIndex - 1]);
  }

  void _scrollHighlightedIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || highlightedIndex < 0) return;
      final key = itemKeys[highlightedIndex];
      final ctx = key?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: const Duration(milliseconds: 80),
        );
      }
    });
  }

  KeyEventResult _handleSearchKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _focusList(initialHighlight: 0);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _handleListKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _moveHighlight(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (highlightedIndex <= 0 && widget.enableSearch) {
        setState(() => highlightedIndex = -1);
        searchFocusNode.requestFocus();
        return KeyEventResult.handled;
      }
      _moveHighlight(-1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.space) {
      _toggleHighlighted();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      handleApply();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Color? _rowColor(int index) {
    if (index != highlightedIndex) return null;
    return widget.selectedColor.withValues(alpha: 0.12);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.enableSearch) ...[
            Container(
              padding: widget.innerPadding ?? const EdgeInsets.all(12.0),
              child: Focus(
                onKeyEvent: _handleSearchKey,
                child: withSemanticsId(
                    ImprestIds.pickerSearch,
                    TextField(
                      controller: searchController,
                      focusNode: searchFocusNode,
                      decoration: widget.searchInputDecoration ??
                          InputDecoration(
                            hintText: widget.searchHint,
                            prefixIcon: Icon(widget.searchIcon, size: 20),
                            border: OutlineInputBorder(
                              borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            isDense: true,
                          ),
                      style: widget.hintTextStyle,
                      onChanged: filterItems,
                      onSubmitted: widget.onFieldSubmitted,
                    )),
              ),
            ),
            Divider(height: 1, color: Colors.grey.shade300),
          ],
          Flexible(
            child: Focus(
              focusNode: listFocusNode,
              onKeyEvent: _handleListKey,
              child: ListView.builder(
                controller: scrollController,
                shrinkWrap: true,
                itemCount: _listItemCount,
                itemBuilder: (context, index) {
                  itemKeys.putIfAbsent(index, () => GlobalKey());
                  if (index == 0) {
                    return Material(
                      color: _rowColor(0),
                      child: InkWell(
                        key: itemKeys[0],
                        onTap: () {
                          setState(() => highlightedIndex = 0);
                          _toggleSelectAll();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: Checkbox(
                                  value: _areAllFilteredSelected,
                                  onChanged: (_) {
                                    setState(() => highlightedIndex = 0);
                                    _toggleSelectAll();
                                  },
                                  activeColor: widget.selectedColor,
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Select All',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  final item = filteredItems[index - 1];
                  final isChecked = selectedItems.contains(item);

                  return Material(
                    color: _rowColor(index),
                    child: InkWell(
                      key: itemKeys[index],
                      onTap: () {
                        setState(() => highlightedIndex = index);
                        toggleItemSelection(item);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: Checkbox(
                                value: isChecked,
                                onChanged: (_) {
                                  setState(() => highlightedIndex = index);
                                  toggleItemSelection(item);
                                },
                                activeColor: widget.selectedColor,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DefaultTextStyle(
                                style: widget.selectedItemTextStyle ?? Theme.of(context).textTheme.bodyMedium ?? const TextStyle(),
                                child: widget.itemBuilder(item),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade300)),
              color: Colors.grey.shade50,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${selectedItems.length} selected',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                if (widget.alwaysShowApply || selectedItems.isNotEmpty)
                  TextButton(
                    onPressed: handleApply,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Apply',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- _OverlayDropdown (The Overlay Manager - FIX APPLIED HERE) ---

class _OverlayDropdown<T> {
  static OverlayEntry? _staticOverlayEntry;

  static void hide() {
    if (_staticOverlayEntry != null && _staticOverlayEntry!.mounted) {
      _staticOverlayEntry!.remove();
    }
    _staticOverlayEntry = null;
  }

  void show({
    required BuildContext context,
    required LayerLink layerLink,
    required GlobalKey buttonKey,
    required List<T> items,
    required Widget Function(T item) itemBuilder,
    required String Function(T item) searchStringBuilder,
    required void Function(List<T> selectedItems) onItemsSelected,
    required String searchHint,
    required double dropdownWidth,
    EdgeInsetsGeometry? innerPadding,
    Color? focusedColor,
    InputDecoration? searchInputDecoration,
    TextStyle? hintTextStyle,
    TextStyle? selectedItemTextStyle,
    String? initialSearchText,
    IconData searchIcon = Icons.search,
    List<T> initialSelectedItems = const [],
    BorderRadius? borderRadius,
    double maxHeight = 300,
    bool preferAbove = false,
    void Function(List<T> selectedItems)? onDone,
    VoidCallback? onCancel,
    bool enableSearch = true,
    bool alwaysShowApply = true,
  }) {
    _OverlayDropdown.hide();

    final renderBox = buttonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final buttonSize = renderBox.size;
    final fieldOffset = renderBox.localToGlobal(Offset.zero);

    final mediaQuery = MediaQuery.of(context);
    final screenHeight = mediaQuery.size.height;
    final padding = mediaQuery.padding;

    const gap = 8.0;
    final spaceBelow = screenHeight - fieldOffset.dy - buttonSize.height - padding.bottom;
    final spaceAbove = fieldOffset.dy - padding.top;

    final maxPossibleAvailable = (spaceAbove > spaceBelow ? spaceAbove : spaceBelow) - gap;
    final estimatedHeight = _resolvePanelHeight(
      maxHeight: maxHeight,
      available: maxPossibleAvailable,
      itemCount: items.length,
      enableSearch: enableSearch,
    );

    final showAbove = (preferAbove && spaceAbove > 200) || (spaceBelow < estimatedHeight && spaceAbove > spaceBelow);
    final available = (showAbove ? spaceAbove : spaceBelow) - gap;
    final panelHeight = _resolvePanelHeight(
      maxHeight: maxHeight,
      available: available,
      itemCount: items.length,
      enableSearch: enableSearch,
    );

    void cancelAndClose() {
      onCancel?.call();
      _OverlayDropdown.hide();
    }

    _staticOverlayEntry = OverlayEntry(
      builder: (context) => Actions(
        actions: <Type, Action<Intent>>{
          DismissIntent: CallbackAction<DismissIntent>(
            onInvoke: (intent) {
              cancelAndClose();
              return null;
            },
          ),
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: Focus(
                autofocus: true,
                onKeyEvent: (node, event) {
                  if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
                    cancelAndClose();
                    return KeyEventResult.handled;
                  }
                  return KeyEventResult.ignored;
                },
                child: GestureDetector(
                  onTap: cancelAndClose,
                  child: Container(color: Colors.transparent),
                ),
              ),
            ),
            Positioned(
              width: buttonSize.width,
              child: CompositedTransformFollower(
                link: layerLink,
                showWhenUnlinked: false,
                offset: Offset(0, showAbove ? -panelHeight : buttonSize.height),
                child: Material(
                  elevation: 8,
                  borderRadius: borderRadius ?? BorderRadius.circular(8),
                  child: Container(
                    constraints: BoxConstraints(maxHeight: panelHeight),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: borderRadius ?? BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: _CustomMultiSelectSearchableDropdown<T>(
                      onClose: cancelAndClose,
                      onApply: (selectedItems) {
                        onItemsSelected(selectedItems);
                        onDone?.call(selectedItems);
                        _OverlayDropdown.hide();
                      },
                      initialSelectedItems: initialSelectedItems,
                      initialSearchText: initialSearchText,
                      items: items,
                      innerPadding: innerPadding,
                      itemBuilder: itemBuilder,
                      searchStringBuilder: searchStringBuilder,
                      onItemsSelected: onItemsSelected,
                      searchHint: searchHint,
                      selectedColor: focusedColor ?? Colors.blue,
                      searchInputDecoration: searchInputDecoration,
                      hintTextStyle: hintTextStyle,
                      selectedItemTextStyle: selectedItemTextStyle,
                      searchIcon: searchIcon,
                      borderRadius: BorderRadius.circular(6),
                      maxHeight: panelHeight,
                      enableSearch: enableSearch,
                      alwaysShowApply: alwaysShowApply,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    Overlay.of(context).insert(_staticOverlayEntry!);
  }
}

// --- showCustomMultiSelectSearchableDropdown (Utility Function) ---

Future<List<T>?> showCustomMultiSelectSearchableDropdown<T>(
  BuildContext context, {
  required LayerLink layerLink,
  required GlobalKey buttonKey,
  required List<T> items,
  required Widget Function(T item) itemBuilder,
  required String Function(T item) searchStringBuilder,
  required void Function(List<T> selectedItems) onItemsSelected,
  required String searchHint,
  required double dropdownBoxWidth,
  EdgeInsetsGeometry? innerPadding,
  Color? focusedColor,
  InputDecoration? searchInputDecoration,
  TextStyle? hintTextStyle,
  TextStyle? selectedItemTextStyle,
  String? initialSearchText,
  IconData searchIcon = Icons.search,
  List<T> initialSelectedItems = const [],
  BorderRadius? borderRadius = const BorderRadius.all(Radius.circular(8)),
  double maxHeight = 300,
  bool preferAbove = false,
  void Function(List<T> selectedItems)? onDone,
  bool enableSearch = true,
  bool alwaysShowApply = true,
}) async {
  final completer = Completer<List<T>?>();

  _OverlayDropdown<T>().show(
    context: context,
    layerLink: layerLink,
    buttonKey: buttonKey,
    items: items,
    itemBuilder: itemBuilder,
    searchStringBuilder: searchStringBuilder,
    onItemsSelected: onItemsSelected,
    searchHint: searchHint,
    dropdownWidth: dropdownBoxWidth,
    innerPadding: innerPadding,
    focusedColor: focusedColor,
    searchInputDecoration: searchInputDecoration,
    hintTextStyle: hintTextStyle,
    selectedItemTextStyle: selectedItemTextStyle,
    initialSearchText: initialSearchText,
    searchIcon: searchIcon,
    initialSelectedItems: initialSelectedItems,
    borderRadius: borderRadius,
    maxHeight: maxHeight,
    preferAbove: preferAbove,
    enableSearch: enableSearch,
    alwaysShowApply: alwaysShowApply,
    onDone: (selectedItems) {
      onDone?.call(selectedItems);
      if (!completer.isCompleted) {
        completer.complete(selectedItems);
      }
    },
    onCancel: () {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    },
  );

  return completer.future;
}

// --- CustomMultiSelectSearchableDropdownWidget (The Public Widget) ---

class CustomMultiSelectSearchableDropdownWidget<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(T item) itemBuilder;
  final String Function(T item) searchStringBuilder;
  final String Function(int selectedCount)? itemsSelectedTextBuilder;
  final void Function(List<T> selectedItems)? onChanged;
  final void Function(List<T> selectedItems)? onDone;
  final String hint;
  final double dropdownBoxWidth;
  final double? radius;
  final String Function(T item) titleBuilder;
  final Color? focusedColor;
  final InputDecoration? searchInputDecoration;
  final TextStyle? hintTextStyle;
  final TextStyle? selectedItemTextStyle;
  final IconData searchIcon;
  final BorderRadius? searchFieldBorderRadius;
  final EdgeInsetsGeometry? innerPadding;
  final InputDecoration? buttonInputDecoration;
  final FocusNode focusNode;
  final Color? focusedBorderColor;
  final Color? fieldFillColor;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final double maxHeight;
  final bool enableTooltip;
  final Duration tooltipWaitDuration;
  final bool preferAbove;
  final bool enableSearch;
  final bool alwaysShowApply;
  final List<T> selectedItems;
  final String? semanticsIdentifier;

  const CustomMultiSelectSearchableDropdownWidget({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.titleBuilder,
    required this.searchStringBuilder,
    required this.onChanged,
    this.onDone,
    this.itemsSelectedTextBuilder,
    required this.focusNode,
    this.hint = 'Select items',
    this.dropdownBoxWidth = 300,
    this.maxHeight = 400,
    this.focusedColor,
    this.selectedItems = const [],
    this.buttonInputDecoration,
    this.innerPadding,
    this.searchInputDecoration,
    this.hintTextStyle,
    this.selectedItemTextStyle,
    this.searchIcon = Icons.search,
    this.searchFieldBorderRadius,
    this.radius,
    this.focusedBorderColor,
    this.fieldFillColor,
    this.prefixIcon,
    this.suffixIcon,
    this.enableTooltip = true,
    this.tooltipWaitDuration = const Duration(milliseconds: 500),
    this.preferAbove = false,
    this.enableSearch = true,
    this.alwaysShowApply = true,
    this.semanticsIdentifier,
  });

  @override
  State<CustomMultiSelectSearchableDropdownWidget<T>> createState() => _CustomMultiSelectSearchableDropdownWidgetState<T>();
}

class _CustomMultiSelectSearchableDropdownWidgetState<T> extends State<CustomMultiSelectSearchableDropdownWidget<T>> {
  final GlobalKey _fieldKey = GlobalKey();
  final LayerLink _layerLink = LayerLink();
  List<T>? _currentSelectedItems;

  List<T> get _effectiveSelectedItems => _currentSelectedItems ?? widget.selectedItems;

  @override
  void initState() {
    super.initState();
    _currentSelectedItems = widget.selectedItems;
    widget.focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant CustomMultiSelectSearchableDropdownWidget<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedItems != oldWidget.selectedItems) {
      _currentSelectedItems = widget.selectedItems;
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_handleFocusChange);

    // 💡 FIX 6: Call the static hide method to guarantee the global OverlayEntry is removed
    // when the parent widget (report screen) is popped.
    _OverlayDropdown.hide();

    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _showDropdown(BuildContext context, {String? initialSearchText}) async {
    if (widget.onChanged == null) return;

    await showCustomMultiSelectSearchableDropdown<T>(
      context,
      layerLink: _layerLink,
      buttonKey: _fieldKey,
      initialSelectedItems: _effectiveSelectedItems,
      items: widget.items,
      innerPadding: widget.innerPadding,
      itemBuilder: widget.itemBuilder,
      searchStringBuilder: widget.searchStringBuilder,
      onItemsSelected: (_) {},
      onDone: (items) {
        if (_enabled) {
          setState(() {
            _currentSelectedItems = items;
          });
          widget.onChanged!(items);
          widget.onDone?.call(items);
        }
      },
      searchHint: 'Search...',
      dropdownBoxWidth: widget.dropdownBoxWidth,
      focusedColor: widget.focusedColor,
      searchInputDecoration: widget.searchInputDecoration,
      hintTextStyle: widget.hintTextStyle,
      selectedItemTextStyle: widget.selectedItemTextStyle,
      searchIcon: widget.searchIcon,
      borderRadius: widget.searchFieldBorderRadius,
      initialSearchText: initialSearchText,
      maxHeight: widget.maxHeight,
      preferAbove: widget.preferAbove,
      enableSearch: widget.enableSearch,
      alwaysShowApply: widget.alwaysShowApply,
    );
  }

  bool get _enabled => widget.items.isNotEmpty && widget.onChanged != null;

  String get _tooltipText {
    final items = _effectiveSelectedItems;
    if (items.isEmpty) return '';
    final itemTitles = items.map((item) => widget.titleBuilder(item)).join('\n');
    return '${items.length} selected:\n$itemTitles';
  }

  Widget _buildFieldContent() {
    final items = _effectiveSelectedItems;
    if (items.isEmpty) {
      return Text(
        widget.hint,
        style: widget.hintTextStyle ?? Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey),
      );
    }

    if (items.length == 1) {
      return Text(
        widget.titleBuilder(items.first),
        style: widget.selectedItemTextStyle ?? Theme.of(context).textTheme.bodyMedium,
        overflow: TextOverflow.ellipsis,
      );
    }

    final count = items.length;
    return Text(
      widget.itemsSelectedTextBuilder != null ? widget.itemsSelectedTextBuilder!(count) : '$count items selected',
      style: widget.selectedItemTextStyle ?? Theme.of(context).textTheme.bodyMedium,
      overflow: TextOverflow.ellipsis,
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget field = CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        height: 40,
        key: _fieldKey,
        decoration: BoxDecoration(
          color: widget.fieldFillColor ?? Theme.of(context).inputDecorationTheme.fillColor ?? Colors.grey[50],
          borderRadius: BorderRadius.circular(widget.radius ?? 8),
          border: Border.all(
            color: widget.focusNode.hasFocus ? (widget.focusedBorderColor ?? Theme.of(context).primaryColor) : Colors.grey.shade300,
            width: widget.focusNode.hasFocus ? 2 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _enabled ? () => _showDropdown(context) : null,
            borderRadius: BorderRadius.circular(widget.radius ?? 8),
            // Inside the InkWell so the id merges into the field's own node. Wrapped around the
            // whole field it formed a parent node that Flutter web stripped once items loaded.
            child: withSemanticsId(
                widget.semanticsIdentifier,
                Focus(
                  focusNode: widget.focusNode,
                  onKeyEvent: (node, event) {
                    if (event is KeyDownEvent && _enabled && DropdownKeys.opensList(event)) {
                      _showDropdown(context);
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        if (widget.prefixIcon != null) ...[
                          widget.prefixIcon!,
                          const SizedBox(width: 8),
                        ],
                        Expanded(child: _buildFieldContent()),
                        widget.suffixIcon ?? const Icon(Icons.keyboard_arrow_down, size: 20, color: Colors.grey),
                      ],
                    ),
                  ),
                )),
          ),
        ),
      ),
    );

    if (widget.enableTooltip && _effectiveSelectedItems.isNotEmpty && _tooltipText.isNotEmpty) {
      return Tooltip(
        message: _tooltipText,
        waitDuration: widget.tooltipWaitDuration,
        preferBelow: false,
        textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 12,
              color: Colors.white,
            ),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(6),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: field,
      );
    }

    return field;
  }
}
