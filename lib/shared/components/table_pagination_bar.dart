import 'dart:math' as math;

import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/textfield.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';

class TablePaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int itemsPerPage;
  final ValueChanged<int> onPageChange;
  final ValueChanged<int> onItemsPerPageChange;
  final List<int> itemsPerPageOptions;
  final String? semanticsIdPrefix;

  const TablePaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.itemsPerPage,
    required this.onPageChange,
    required this.onItemsPerPageChange,
    this.itemsPerPageOptions = const [5, 10, 20, 50],
    this.semanticsIdPrefix,
  });

  String? _id(String suffix) =>
      semanticsIdPrefix == null ? null : '$semanticsIdPrefix.pagination.$suffix';

  @override
  Widget build(BuildContext context) {
    final startItem = totalItems == 0 ? 0 : ((currentPage - 1) * itemsPerPage) + 1;
    final endItem = totalItems == 0 ? 0 : math.min(currentPage * itemsPerPage, totalItems);

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        color: Colors.grey.shade50,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Text(
            'Showing $startItem-$endItem of $totalItems records',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const Spacer(),
          if (totalPages > 1) ...[
            const SizedBox(height: 4),
            _TablePageControls(
              currentPage: currentPage,
              totalPages: totalPages,
              onPageChange: onPageChange,
              semanticsIdPrefix: semanticsIdPrefix,
            ),
          ],
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Show:', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(width: 4),
              withSemanticsId(
                _id('page_size'),
                DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: itemsPerPageOptions.contains(itemsPerPage) ? itemsPerPage : itemsPerPageOptions.first,
                    items: itemsPerPageOptions
                        .map(
                          (value) => DropdownMenuItem<int>(
                            value: value,
                            child: Text('$value'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) onItemsPerPageChange(value);
                    },
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TablePageControls extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageChange;
  final String? semanticsIdPrefix;

  const _TablePageControls({
    required this.currentPage,
    required this.totalPages,
    required this.onPageChange,
    this.semanticsIdPrefix,
  });

  String? _id(String suffix) =>
      semanticsIdPrefix == null ? null : '$semanticsIdPrefix.pagination.$suffix';

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _navButton(
          context,
          icon: Icons.first_page,
          enabled: currentPage > 1,
          onPressed: () => onPageChange(1),
          tooltip: 'First page',
          semanticsIdentifier: _id('first'),
        ),
        _navButton(
          context,
          icon: Icons.chevron_left,
          enabled: currentPage > 1,
          onPressed: () => onPageChange(currentPage - 1),
          tooltip: 'Previous page',
          semanticsIdentifier: _id('prev'),
        ),
        const Gap(8),
        Text(
          'Page $currentPage of $totalPages',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const Gap(8),
        _navButton(
          context,
          icon: Icons.chevron_right,
          enabled: currentPage < totalPages,
          onPressed: () => onPageChange(currentPage + 1),
          tooltip: 'Next page',
          semanticsIdentifier: _id('next'),
        ),
        _navButton(
          context,
          icon: Icons.last_page,
          enabled: currentPage < totalPages,
          onPressed: () => onPageChange(totalPages),
          tooltip: 'Last page',
          semanticsIdentifier: _id('last'),
        ),
        const Gap(12),
        _pageGoField(context),
      ],
    );
  }

  Widget _navButton(
    BuildContext context, {
    required IconData icon,
    required bool enabled,
    required VoidCallback onPressed,
    required String tooltip,
    String? semanticsIdentifier,
  }) {
    return withSemanticsId(
      semanticsIdentifier,
      IconButton(
        icon: Icon(icon),
        onPressed: enabled ? onPressed : null,
        tooltip: tooltip,
        iconSize: 20,
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      ),
    );
  }

  Widget _pageGoField(BuildContext context) {
    final controller = TextEditingController();
    const controlHeight = 32.0;
    return SizedBox(
      height: controlHeight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            height: controlHeight,
            child: Align(
              alignment: Alignment.center,
              child: Text(
                'Page',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: controlHeight,
            width: 80,
            child: CustomTextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppPrimaryButton(
            label: 'Go',
            height: controlHeight,
            onPressed: () {
              final text = controller.text;
              if (text.isEmpty) return;
              final page = int.tryParse(text);
              if (page == null) return;
              if (page < 1) {
                onPageChange(1);
              } else if (page > totalPages) {
                onPageChange(totalPages);
              } else {
                onPageChange(page);
              }
            },
          ),
        ],
      ),
    );
  }
}
