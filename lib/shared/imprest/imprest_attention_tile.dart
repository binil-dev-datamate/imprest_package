import 'package:flutter/material.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Colour for an alert level: critical/failed red, warning orange,
/// action/info blue, ok green.
Color imprestLevelColor(AlertLevel level) => switch (level) {
      AlertLevel.ok => AppColors.statusAccepted,
      AlertLevel.info || AlertLevel.action => AppColors.statusNoAction,
      AlertLevel.warning => AppColors.statusPending,
      AlertLevel.critical || AlertLevel.failed => AppColors.statusRejected,
    };

/// One "needs your attention" row on the home screen: a 4 px stripe in the
/// level colour, a 28 px count badge, the title (13 px w600) over a one-line
/// message (12 px grey), the amount when present, and a chevron.
/// About 56 px tall; Enter or a click opens it.
class ImprestAttentionTile extends StatelessWidget {
  const ImprestAttentionTile({
    super.key,
    required this.level,
    required this.count,
    required this.title,
    required this.message,
    this.amount,
    this.onTap,
  });

  final AlertLevel level;
  final int count;
  final String title;
  final String message;

  /// Already formatted; hidden when null.
  final String? amount;
  final VoidCallback? onTap;

  static const stripeWidth = 4.0;

  @override
  Widget build(BuildContext context) {
    final color = imprestLevelColor(level);
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      container: true,
      button: onTap != null,
      label: '$title, $count. $message${amount == null ? '' : ', $amount'}',
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.borderColorGrey),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: primary.withValues(alpha: 0.04),
          focusColor: primary.withValues(alpha: 0.08),
          child: ExcludeSemantics(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(key: const ValueKey('attention-stripe'), width: stripeWidth, color: color),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text('$count', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(message,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
                              ],
                            ),
                          ),
                          if (amount != null) ...[
                            const SizedBox(width: 12),
                            Text(amount!, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13)),
                          ],
                          if (onTap != null) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right, size: 18, color: AppColors.textGreyColor),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
