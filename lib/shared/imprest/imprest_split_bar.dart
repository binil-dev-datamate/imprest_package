import 'package:flutter/material.dart';
import 'package:imprest_cash/theme/colors.dart';

/// One coloured part of an [ImprestSplitBar].
class SplitSegment {
  const SplitSegment({required this.label, required this.value, required this.color, required this.display});

  final String label;
  final double value;
  final Color color;

  /// Formatted value, shown in the tooltip.
  final String display;
}

/// An 8 px rounded bar showing how [total] splits into [segments]; anything
/// left over stays grey. Each segment has a tooltip with its label and value.
class ImprestSplitBar extends StatelessWidget {
  const ImprestSplitBar({super.key, required this.segments, required this.total});

  final List<SplitSegment> segments;
  final double total;

  static const height = 8.0;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(builder: (context, c) {
          final width = c.maxWidth;
          var used = 0.0;
          final children = <Widget>[];
          for (final s in segments) {
            if (total <= 0 || s.value <= 0) continue;
            final w = (s.value / total * width).clamp(0.0, width - used);
            if (w <= 0) continue;
            used += w;
            children.add(Tooltip(
              message: '${s.label}: ${s.display}',
              child: Container(key: ValueKey('split-${s.label}'), width: w, color: s.color),
            ));
          }
          return Container(
            color: AppColors.borderColorGrey,
            child: Row(children: children),
          );
        }),
      ),
    );
  }
}
