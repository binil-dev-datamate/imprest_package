import 'package:flutter/material.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Compact file row used in place of Material chips: a 16 px icon and a
/// 13 px name. Opens the file when [onOpen] is set; shows a remove "x" when
/// [onRemove] is set.
class ImprestAttachmentLink extends StatelessWidget {
  const ImprestAttachmentLink({super.key, required this.icon, required this.label, this.onOpen, this.onRemove});

  final IconData icon;
  final String label;
  final VoidCallback? onOpen;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = onOpen == null ? theme.colorScheme.onSurface : theme.colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: AppColors.textGreyColor),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: color,
                      decoration: onOpen == null ? null : TextDecoration.underline,
                      decorationColor: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (onRemove != null)
          IconButton(
            tooltip: 'Remove $label',
            visualDensity: VisualDensity.compact,
            iconSize: 16,
            icon: const Icon(Icons.close),
            onPressed: onRemove,
          ),
      ],
    );
  }
}

/// A short grey line with a check icon, for facts such as "Paper bill received".
class ImprestCheckNote extends StatelessWidget {
  const ImprestCheckNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle_outline, size: 14, color: AppColors.statusAccepted),
        const SizedBox(width: 4),
        Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textGreyColor)),
      ],
    );
  }
}
