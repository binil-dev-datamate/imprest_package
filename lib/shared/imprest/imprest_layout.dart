import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Spacing used on every Imprest screen: 24 px between sections, 12 px from
/// a section title to its fields, 4 px from a field to its hint.
abstract final class ImprestGaps {
  static const section = Gap(AppSpacing.xl);
  static const titleToBody = Gap(AppSpacing.md);
  static const fieldToHint = Gap(AppSpacing.xs);
}

/// Section heading: 14 px w600 title over an optional 12 px grey line, with
/// an optional widget on the right (for example an "Add" button).
class ImprestSectionTitle extends StatelessWidget {
  const ImprestSectionTitle(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        if (subtitle != null) ...[
          const Gap(AppSpacing.xxs),
          Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
        ],
      ],
    );
    if (trailing == null) return text;
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: text), trailing!]);
  }
}

enum ImprestNoteTone { info, warning, error, success }

/// A note in a tinted box (radius 8, padding 12, 13 px text, 16 px icon).
/// [info] is neutral grey; the others use the status colours.
class ImprestInfoNote extends StatelessWidget {
  const ImprestInfoNote(this.text, {super.key, this.tone = ImprestNoteTone.info, this.action});

  final String text;
  final ImprestNoteTone tone;

  /// Optional button on the right, e.g. a link to the screen that fixes it.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (tone) {
      ImprestNoteTone.info => (AppColors.textGreyColor, Icons.info_outline),
      ImprestNoteTone.warning => (AppColors.statusPending, Icons.warning_amber_rounded),
      ImprestNoteTone.error => (AppColors.statusRejected, Icons.error_outline),
      ImprestNoteTone.success => (AppColors.statusAccepted, Icons.check_circle_outline),
    };
    final neutral = tone == ImprestNoteTone.info;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: neutral ? null : color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: neutral ? AppColors.borderColorGrey : color.withValues(alpha: 0.35)),
      ),
      child: Row(children: [
        Icon(icon, size: 16, color: color),
        const Gap(AppSpacing.sm),
        Expanded(
          child: Text(text, style: TextStyle(fontSize: 13, color: neutral ? AppColors.textGreyColor : Colors.black87)),
        ),
        if (action != null) ...[const Gap(AppSpacing.sm), action!],
      ]),
    );
  }
}

/// A field with a one-line 12 px grey explanation under it.
class ImprestFieldWithHint extends StatelessWidget {
  const ImprestFieldWithHint({super.key, required this.field, required this.hint});

  final Widget field;
  final String hint;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          field,
          ImprestGaps.fieldToHint,
          Text(hint, style: const TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
        ],
      );
}

/// Label over value, for read-only summaries (12 px grey label, 14 px value).
class ImprestLabelValue extends StatelessWidget {
  const ImprestLabelValue(this.label, this.value, {super.key, this.emphasis = false, this.alignEnd = false});

  final String label;
  final String value;
  final bool emphasis;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
          const Gap(AppSpacing.xxs),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: emphasis ? FontWeight.w600 : FontWeight.w500)),
        ],
      );
}
