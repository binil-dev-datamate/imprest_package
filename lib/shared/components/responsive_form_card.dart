/// Scrollable, centered card shell and responsive action bar for form screens.
///
/// Designed as a thin, domain-agnostic companion to [ResponsiveFormSection]:
/// - Centers the card vertically and horizontally when the viewport is taller
///   than the card.
/// - Automatically enables smooth vertical scrolling (with an owned
///   [ScrollController] so stacked routes never collide) when the viewport is
///   shorter than the card.
/// - Caps the card at [maxWidth] on wide monitors while shrinking cleanly on
///   narrow viewports without ever introducing a horizontal scrollbar.
///
/// Usage:
/// ```dart
/// ResponsiveFormCard(
///   maxWidth: AppLayout.standardFormCardMaxWidth,
///   child: Column(
///     mainAxisSize: MainAxisSize.min,
///     children: [
///       headerIcon,
///       AppGap.v12,
///       ResponsiveFormSection(fields: [...]),
///       AppGap.v24,
///       ResponsiveFormActionBar(actions: [saveButton]),
///     ],
///   ),
/// )
/// ```
library responsive_form_card;

import 'dart:math' as math;

import 'package:imprest_cash/core/design/app_layout.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:flutter/material.dart';

/// Centered, vertically scrollable form card container driven strictly by its
/// parent [BoxConstraints].
class ResponsiveFormCard extends StatefulWidget {
  const ResponsiveFormCard({
    super.key,
    required this.child,
    this.maxWidth = AppLayout.standardFormCardMaxWidth,
    this.topContent,
    this.topContentSpacing = AppSpacing.lg,
    this.cardPadding,
    this.decoration,
  }) : assert(maxWidth > 0, 'maxWidth must be positive');

  /// The form body rendered inside the card surface.
  final Widget child;

  /// Maximum outer width of the card (e.g. [AppLayout.compactFormCardMaxWidth]
  /// or [AppLayout.standardFormCardMaxWidth]).
  final double maxWidth;

  /// Optional widget rendered directly above the card surface inside the same
  /// centered, scrollable column (e.g., Login logo and title).
  final Widget? topContent;

  /// Vertical spacing between [topContent] and the card surface.
  final double topContentSpacing;

  /// Internal padding of the card surface. When omitted, adapts from 24 px on
  /// standard widths to 16 px on narrow widths.
  final EdgeInsetsGeometry? cardPadding;

  /// Surface decoration for the card. Defaults to the standard elevated white
  /// master card decoration.
  final BoxDecoration? decoration;

  /// Standard white master form card decoration shared across master screens.
  static const BoxDecoration defaultDecoration = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.all(Radius.circular(8)),
    boxShadow: [
      BoxShadow(
        color: Colors.black12,
        blurRadius: 6,
        spreadRadius: 2,
        offset: Offset(0, 2),
      ),
    ],
  );

  @override
  State<ResponsiveFormCard> createState() => _ResponsiveFormCardState();
}

class _ResponsiveFormCardState extends State<ResponsiveFormCard> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final hasWidth = constraints.hasBoundedWidth;
        final hasHeight = constraints.hasBoundedHeight;

        final outerHPad = hasWidth && constraints.maxWidth < AppLayout.formCardCompactOuterWidth
            ? AppSpacing.lg
            : AppSpacing.xl;
        final outerVPad = hasHeight && constraints.maxHeight < AppLayout.formCardCompactOuterHeight
            ? AppSpacing.lg
            : AppSpacing.xl;

        final minBodyHeight = hasHeight
            ? math.max(0.0, constraints.maxHeight - outerVPad * 2)
            : 0.0;

        final resolvedCardPadding = widget.cardPadding ??
            EdgeInsets.all(
              hasWidth && constraints.maxWidth < AppLayout.formSectionNarrowMaxWidth
                  ? AppSpacing.lg
                  : AppSpacing.xl,
            );

        final cardSurface = DecoratedBox(
          decoration: widget.decoration ?? ResponsiveFormCard.defaultDecoration,
          child: Padding(
            padding: resolvedCardPadding,
            child: widget.child,
          ),
        );

        return Scrollbar(
          controller: _scrollController,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.symmetric(
              horizontal: outerHPad,
              vertical: outerVPad,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minBodyHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: widget.maxWidth),
                  child: SizedBox(
                    width: double.infinity,
                    child: widget.topContent == null
                        ? cardSurface
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              widget.topContent!,
                              SizedBox(height: widget.topContentSpacing),
                              cardSurface,
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Centered, bounded-width action button bar that replaces window-percentage
/// button widths (`MediaQuery.of(context).size.width * .25`).
///
/// Places actions side-by-side up to [maxButtonWidth] each, shrinking cleanly
/// as parent width narrows, and stacks vertically when narrower than
/// [AppLayout.formActionStackThreshold].
class ResponsiveFormActionBar extends StatelessWidget {
  const ResponsiveFormActionBar({
    super.key,
    required this.actions,
    this.maxButtonWidth = AppLayout.formActionButtonMaxWidth,
    this.spacing = AppSpacing.lg,
  })  : assert(maxButtonWidth > 0, 'maxButtonWidth must be positive'),
        assert(spacing >= 0, 'spacing must be non-negative');

  /// Action widgets (typically `AppPrimaryButton(fullWidth: true, ...)`).
  final List<Widget> actions;

  /// Maximum width of each button in horizontal layout.
  final double maxButtonWidth;

  /// Gap between adjacent actions.
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final shouldStack = constraints.hasBoundedWidth &&
            constraints.maxWidth < AppLayout.formActionStackThreshold &&
            actions.length > 1;

        if (shouldStack) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0 && spacing > 0) SizedBox(height: spacing),
                actions[i],
              ],
            ],
          );
        }

        final totalGaps = spacing * (actions.length - 1);
        final buttonWidth = constraints.hasBoundedWidth
            ? math.min(
                maxButtonWidth,
                math.max(0.0, (constraints.maxWidth - totalGaps) / actions.length),
              )
            : maxButtonWidth;

        return Row(
          mainAxisSize: constraints.hasBoundedWidth ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0 && spacing > 0) SizedBox(width: spacing),
              SizedBox(
                width: buttonWidth,
                child: actions[i],
              ),
            ],
          ],
        );
      },
    );
  }
}
