import 'package:flutter/material.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Small coloured status label used in Imprest lists and headers.
class ImprestStatusChip extends StatelessWidget {
  const ImprestStatusChip({super.key, required this.label, required this.color});

  ImprestStatusChip.request(RequestStatus status, {super.key})
      : label = status.label,
        color = switch (status) {
          RequestStatus.pending => AppColors.statusPending,
          RequestStatus.issued => AppColors.statusNoAction,
          RequestStatus.closed => Colors.indigo,
          RequestStatus.signed => Colors.teal,
          RequestStatus.refilled => AppColors.statusAccepted,
          RequestStatus.cancelled || RequestStatus.unknown => Colors.grey.shade600,
        };

  ImprestStatusChip.bill(BillStatus status, {super.key})
      : label = status.label,
        color = switch (status) {
          BillStatus.waiting => AppColors.statusPending,
          BillStatus.accepted => AppColors.statusAccepted,
          BillStatus.returned => AppColors.statusRejected,
          BillStatus.unknown => Colors.grey.shade600,
        };

  ImprestStatusChip.pool(PoolStatus status, {super.key})
      : label = status.label,
        color = switch (status) {
          PoolStatus.active => AppColors.statusAccepted,
          PoolStatus.draft || PoolStatus.awaitingCustodianSignature => AppColors.statusPending,
          PoolStatus.closed || PoolStatus.unknown => Colors.grey.shade600,
        };

  ImprestStatusChip.change(PoolChangeStatus status, {super.key})
      : label = status.label,
        color = switch (status) {
          PoolChangeStatus.pending => AppColors.statusPending,
          PoolChangeStatus.approved => AppColors.statusAccepted,
          PoolChangeStatus.rejected => AppColors.statusRejected,
          PoolChangeStatus.unknown => Colors.grey.shade600,
        };

  ImprestStatusChip.recoup(RecoupStatus status, {super.key})
      : label = status.label,
        color = status == RecoupStatus.posted ? AppColors.statusAccepted : Colors.grey.shade600;

  ImprestStatusChip.level(AlertLevel level, {super.key, String? text})
      : label = text ?? level.wire,
        color = switch (level) {
          AlertLevel.ok => AppColors.statusAccepted,
          AlertLevel.info => AppColors.statusNoAction,
          AlertLevel.action => AppColors.statusNoAction,
          AlertLevel.warning => AppColors.statusPending,
          AlertLevel.critical || AlertLevel.failed => AppColors.statusRejected,
        };

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Status $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        // 12 px like Accounting's status chips; the theme's labelSmall is 8 px.
        child: Text(label,
            maxLines: 1, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
