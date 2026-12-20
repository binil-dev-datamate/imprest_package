/// Pure, parent-width-driven responsive layout section for forms.
///
/// Adapts strictly to the width given by its parent via [LayoutBuilder] (never
/// [MediaQuery]), enforces a maximum content width, aligns every row of fields
/// at the top, preserves column shares for odd trailing fields without
/// stretching them across the row, and shrink-wraps vertically so it can sit
/// safely inside any scrollable page.
///
/// Usage:
/// ```dart
/// ResponsiveFormSection(
///   fields: [
///     FormSectionField(span: FormFieldSpan.threeQuarters, child: nameField),
///     FormSectionField(span: FormFieldSpan.quarter, child: codeField),
///     FormSectionField(child: paymentTypeDropdown),
///   ],
/// )
/// ```
library responsive_form_section;

import 'dart:math' as math;

import 'package:imprest_cash/core/design/app_layout.dart';
import 'package:flutter/widgets.dart';

/// Available-width layout tier resolved by [ResponsiveFormSection].
enum FormSectionBreakpoint {
  /// Narrow parent width (`< AppLayout.formSectionNarrowMaxWidth`): 1 column.
  narrow,

  /// Medium parent width (`formSectionNarrowMaxWidth` to `< formSectionMediumMaxWidth`):
  /// up to 2 columns.
  medium,

  /// Wide parent width (`>= AppLayout.formSectionMediumMaxWidth`): full
  /// multi-column track layout.
  wide,
}

/// Resolves the active [FormSectionBreakpoint] from an available logical width.
///
/// [mediumMinWidth] and [wideMinWidth] override the default tier boundaries
/// (for wide page sections such as voucher headers).
FormSectionBreakpoint resolveFormSectionBreakpoint(
  double availableWidth, {
  double mediumMinWidth = AppLayout.formSectionNarrowMaxWidth,
  double wideMinWidth = AppLayout.formSectionMediumMaxWidth,
}) {
  if (availableWidth < mediumMinWidth) {
    return FormSectionBreakpoint.narrow;
  }
  if (availableWidth < wideMinWidth) {
    return FormSectionBreakpoint.medium;
  }
  return FormSectionBreakpoint.wide;
}

/// Declares how many tracks of the 12-column grid a [FormSectionField] takes
/// at each [FormSectionBreakpoint].
@immutable
class FormFieldSpan {
  const FormFieldSpan._({
    required this.wide,
    required this.medium,
    required this.narrow,
  })  : assert(wide >= 1 && wide <= totalColumns, 'wide span must be 1..$totalColumns'),
        assert(medium >= 1 && medium <= totalColumns, 'medium span must be 1..$totalColumns'),
        assert(narrow >= 1 && narrow <= totalColumns, 'narrow span must be 1..$totalColumns');

  /// Custom track counts on the 12-column grid.
  const FormFieldSpan.custom({
    required int wide,
    int? medium,
    int narrow = totalColumns,
  }) : this._(
          wide: wide,
          medium: medium ?? wide,
          narrow: narrow,
        );

  /// Total logical tracks per row.
  static const int totalColumns = 12;

  /// Full row width across all breakpoints (12 / 12 / 12).
  static const FormFieldSpan full = FormFieldSpan._(
    wide: 12,
    medium: 12,
    narrow: 12,
  );

  /// Half row width on wide & medium; full width stacked on narrow (6 / 6 / 12).
  static const FormFieldSpan half = FormFieldSpan._(
    wide: 6,
    medium: 6,
    narrow: 12,
  );

  /// One-third row width on wide (3-up), half on medium (2-up), full on narrow (4 / 6 / 12).
  static const FormFieldSpan third = FormFieldSpan._(
    wide: 4,
    medium: 6,
    narrow: 12,
  );

  /// Two-thirds row width on wide; full width on medium & narrow (8 / 12 / 12).
  static const FormFieldSpan twoThirds = FormFieldSpan._(
    wide: 8,
    medium: 12,
    narrow: 12,
  );

  /// Three-quarters on wide, two-thirds on medium, full on narrow (9 / 8 / 12).
  /// Pairs cleanly with [quarter] (3 / 4 / 12).
  static const FormFieldSpan threeQuarters = FormFieldSpan._(
    wide: 9,
    medium: 8,
    narrow: 12,
  );

  /// One-quarter on wide, one-third on medium, full on narrow (3 / 4 / 12).
  /// Pairs cleanly with [threeQuarters] (9 / 8 / 12).
  static const FormFieldSpan quarter = FormFieldSpan._(
    wide: 3,
    medium: 4,
    narrow: 12,
  );

  final int wide;
  final int medium;
  final int narrow;

  /// Returns the resolved 1..12 track span for [breakpoint].
  int resolve(FormSectionBreakpoint breakpoint) {
    return switch (breakpoint) {
      FormSectionBreakpoint.narrow => narrow,
      FormSectionBreakpoint.medium => medium,
      FormSectionBreakpoint.wide => wide,
    };
  }
}

/// A single field entry dropped into [ResponsiveFormSection].
@immutable
class FormSectionField {
  const FormSectionField({
    this.key,
    required this.child,
    this.span = FormFieldSpan.full,
    this.startNewRow = false,
  });

  /// Optional stable key for preserving widget [State] and [FocusNode] when
  /// conditional fields are inserted or removed dynamically. When omitted,
  /// falls back to the field's positional index.
  final Key? key;

  /// The form control widget to lay out.
  final Widget child;

  /// How much horizontal track space this field occupies at each breakpoint.
  final FormFieldSpan span;

  /// When `true`, forces this field onto a new row even if space remains on
  /// the preceding row.
  final bool startNewRow;
}

class _RowBreakKey extends ValueKey<int> {
  const _RowBreakKey(super.value);
}

/// A [FormSectionField] paired with its resolved track count for a given tier.
@immutable
class PackedFormField {
  const PackedFormField({
    required this.field,
    required this.span,
  });

  final FormSectionField field;
  final int span;
}

/// Pure row-packing helper used by [ResponsiveFormSection].
///
/// Exposed for deterministic unit testing of row wrapping, [FormSectionField.startNewRow],
/// and multi-breakpoint span resolution.
List<List<PackedFormField>> packFormSectionRows(
  List<FormSectionField> fields,
  FormSectionBreakpoint breakpoint,
) {
  final rows = <List<PackedFormField>>[];
  var currentRow = <PackedFormField>[];
  var usedTracks = 0;

  for (final field in fields) {
    final resolvedSpan = field.span.resolve(breakpoint).clamp(1, FormFieldSpan.totalColumns);
    final mustWrap = currentRow.isNotEmpty &&
        (field.startNewRow || usedTracks + resolvedSpan > FormFieldSpan.totalColumns);

    if (mustWrap) {
      rows.add(currentRow);
      currentRow = <PackedFormField>[];
      usedTracks = 0;
    }

    currentRow.add(PackedFormField(field: field, span: resolvedSpan));
    usedTracks += resolvedSpan;
  }

  if (currentRow.isNotEmpty) {
    rows.add(currentRow);
  }

  return rows;
}

/// Shared, domain-agnostic responsive form section.
///
/// Lays out [fields] according to the width granted by its parent
/// (`constraints.maxWidth` from [LayoutBuilder]) rather than global window size.
class ResponsiveFormSection extends StatelessWidget {
  const ResponsiveFormSection({
    super.key,
    required this.fields,
    this.maxWidth = AppLayout.standardFormCardMaxWidth,
    this.horizontalSpacing = AppLayout.formFieldHorizontalGap,
    this.verticalSpacing = AppLayout.formFieldVerticalGap,
    this.alignment = Alignment.topCenter,
    this.mediumMinWidth = AppLayout.formSectionNarrowMaxWidth,
    this.wideMinWidth = AppLayout.formSectionMediumMaxWidth,
  })  : assert(maxWidth == null || maxWidth > 0, 'maxWidth must be positive'),
        assert(horizontalSpacing >= 0, 'horizontalSpacing must be non-negative'),
        assert(verticalSpacing >= 0, 'verticalSpacing must be non-negative'),
        assert(mediumMinWidth <= wideMinWidth, 'mediumMinWidth must not exceed wideMinWidth');

  /// Width from which the medium tier applies (default: form-card tiers).
  final double mediumMinWidth;

  /// Width from which the wide tier applies (default: form-card tiers).
  final double wideMinWidth;

  /// Ordered fields to lay out.
  final List<FormSectionField> fields;

  /// Optional maximum width cap for the section. Pass `null` to fill all
  /// available parent width (e.g., when an outer card already caps width).
  final double? maxWidth;

  /// Horizontal gutter between adjacent fields in the same row.
  final double horizontalSpacing;

  /// Vertical gap between consecutive rows.
  final double verticalSpacing;

  /// Horizontal alignment when [maxWidth] is narrower than the parent.
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    if (fields.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final fallbackMax = maxWidth ?? AppLayout.standardFormCardMaxWidth;
        final availableWidth = constraints.hasBoundedWidth
            ? (maxWidth != null
                ? math.min(constraints.maxWidth, maxWidth!)
                : constraints.maxWidth)
            : fallbackMax;

        final breakpoint = resolveFormSectionBreakpoint(
          availableWidth,
          mediumMinWidth: mediumMinWidth,
          wideMinWidth: wideMinWidth,
        );
        final packedRows = packFormSectionRows(fields, breakpoint);
        final children = _buildWrapChildren(packedRows, availableWidth);

        final content = SizedBox(
          width: availableWidth,
          child: Wrap(
            spacing: horizontalSpacing,
            runSpacing: verticalSpacing,
            crossAxisAlignment: WrapCrossAlignment.start,
            children: children,
          ),
        );

        if (maxWidth == null) {
          return content;
        }

        return Align(
          alignment: alignment,
          heightFactor: 1.0,
          child: content,
        );
      },
    );
  }

  /// Builds flat, keyed [Wrap] children for all packed rows so every field
  /// stays mounted under the same parent across breakpoint resizes (preserving
  /// [FocusNode]s and widget [State]) while matching full-row column edges to
  /// the sub-pixel on odd trailing rows.
  List<Widget> _buildWrapChildren(
    List<List<PackedFormField>> packedRows,
    double availableWidth,
  ) {
    final children = <Widget>[];
    var fieldIndex = 0;

    for (var rowIndex = 0; rowIndex < packedRows.length; rowIndex++) {
      final row = packedRows[rowIndex];
      var usedTracks = 0;
      for (final item in row) {
        usedTracks += item.span;
      }

      final remainingTracks = FormFieldSpan.totalColumns - usedTracks;
      final trailingUnit = row.last.span;
      final trailingSlots = remainingTracks == 0
          ? 0
          : (remainingTracks + trailingUnit - 1) ~/ trailingUnit;
      final totalRowGaps = (row.length - 1) + trailingSlots;
      final trackPool = math.max(0.0, availableWidth - totalRowGaps * horizontalSpacing);

      var rowItemsWidth = 0.0;
      for (final item in row) {
        final rawWidth = trackPool * (item.span / FormFieldSpan.totalColumns);
        final itemWidth = math.max(0.0, (rawWidth * 100).floorToDouble() / 100);
        rowItemsWidth += itemWidth;

        children.add(
          KeyedSubtree(
            key: item.field.key ?? ValueKey<int>(fieldIndex),
            child: SizedBox(
              width: itemWidth,
              child: item.field.child,
            ),
          ),
        );
        fieldIndex++;
      }

      // Force a clean line break when a non-last row is partial (e.g. startNewRow)
      // without changing the parent container of subsequent real fields.
      if (remainingTracks > 0 && rowIndex < packedRows.length - 1) {
        final rawFiller = availableWidth - rowItemsWidth - row.length * horizontalSpacing;
        final fillerWidth = math.max(0.0, (rawFiller * 100).floorToDouble() / 100);
        if (fillerWidth > 0) {
          children.add(
            SizedBox(
              key: _RowBreakKey(rowIndex),
              width: fillerWidth,
              height: 0,
            ),
          );
        }
      }
    }

    return children;
  }
}

class ResponsiveFormRow extends StatelessWidget {
  const ResponsiveFormRow({
    super.key,
    required this.children,
    this.horizontalSpacing = AppLayout.formFieldHorizontalGap,
    this.verticalSpacing = 0,
  });

  /// Fields in reading (and focus) order.
  final List<Widget> children;

  /// Gap between fields sharing a line.
  final double horizontalSpacing;

  /// Gap between lines once the fields wrap.
  final double verticalSpacing;

  /// Span used for each field when the row holds [count] fields.
  static FormFieldSpan spanFor(int count) {
    if (count <= 1) return FormFieldSpan.full;
    if (count == 2) return FormFieldSpan.half;
    return FormFieldSpan.third;
  }

  @override
  Widget build(BuildContext context) {
    final span = spanFor(children.length);
    return ResponsiveFormSection(
      maxWidth: null,
      horizontalSpacing: horizontalSpacing,
      verticalSpacing: verticalSpacing,
      fields: [
        for (final child in children) FormSectionField(span: span, child: child),
      ],
    );
  }
}
