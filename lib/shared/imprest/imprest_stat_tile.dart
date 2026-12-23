import 'package:flutter/material.dart';
import 'package:imprest_cash/theme/colors.dart';

/// A 32 px rounded square holding an 18 px icon on a 10 % tint.
class ImprestIconBadge extends StatelessWidget {
  const ImprestIconBadge({super.key, required this.icon, required this.color, this.size = 32});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, size: size * 0.56, color: color),
    );
  }
}

/// One figure on the Imprest home screen: an icon badge and 12 px grey label
/// on top, a 20 px w600 value, and an optional 11 px grey caption (for
/// example "24% of fixed"). White tile, 1 px border, radius 10, padding 16,
/// minimum height 96.
class ImprestStatTile extends StatelessWidget {
  const ImprestStatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
    this.caption,
    this.emphasis = false,
  });

  final String label;
  final String value;
  final IconData icon;

  /// Colour of the icon badge; also matches this figure's split-bar segment.
  final Color tint;
  final String? caption;

  /// Highlights the main figure: theme-colour value, a light fill and a
  /// tinted border. (Rounded borders must be one colour all round.)
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      container: true,
      label: [label, value, if (caption != null) caption].join(' '),
      child: Container(
        constraints: const BoxConstraints(minHeight: 96),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: emphasis ? primary.withValues(alpha: 0.04) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: emphasis ? primary.withValues(alpha: 0.4) : AppColors.borderColorGrey),
        ),
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                ImprestIconBadge(icon: icon, color: tint),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
                ),
              ]),
              const SizedBox(height: 12),
              FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: emphasis ? primary : null),
                ),
              ),
              if (caption != null) ...[
                const SizedBox(height: 2),
                Text(caption!, style: const TextStyle(fontSize: 11, color: AppColors.textGreyColor)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A shortcut card: 18 px icon, 16 px w600 count and 12 px label. Clickable
/// (hover, chevron) only when [onTap] is set and the count is above zero.
class ImprestShortcutCard extends StatelessWidget {
  const ImprestShortcutCard({super.key, required this.label, required this.count, required this.icon, this.onTap});

  final String label;
  final int count;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final active = count > 0 && onTap != null;
    final colour = count > 0 ? primary : AppColors.textGreyColor;
    return Semantics(
      container: true,
      button: active,
      label: '$count $label',
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.borderColorGrey),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: active ? onTap : null,
          hoverColor: primary.withValues(alpha: 0.04),
          focusColor: primary.withValues(alpha: 0.08),
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: colour),
                  const SizedBox(width: 10),
                  Text('$count', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colour)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
                  ),
                  if (active) const Icon(Icons.chevron_right, size: 16, color: AppColors.textGreyColor),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
