import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_attention/data/entities/attention_item.dart';
import 'package:imprest_cash/features/imprest_attention/presentation/view_model/imprest_attention_cubit.dart';
import 'package:imprest_cash/features/imprest_request/data/model/request_list_mode.dart';
import 'package:imprest_cash/shared/imprest/imprest_attention_tile.dart';
import 'package:imprest_cash/shared/imprest/imprest_stat_tile.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Lists what needs the user's attention; each row opens the right screen.
class AttentionPanel extends StatelessWidget {
  const AttentionPanel({super.key, this.onReturn});

  /// Called after the opened screen is closed (to refresh the home screen).
  final VoidCallback? onReturn;

  /// Screen that deals with [type]. Dues and overdue alerts go to the
  /// branch queue for staff who handle cash, otherwise to the user's own list.
  static String routeFor(AttentionType type) {
    final staff = ImprestPermissionManager.canHandleCash || ImprestPermissionManager.canReadAllRequests;
    return switch (type) {
      AttentionType.fundingSignaturePending || AttentionType.lowCashInBox => ImprestRoutes.pool,
      AttentionType.pendingPoolChange => ImprestRoutes.poolChanges,
      AttentionType.pendingCashRequests => ImprestRoutes.requestList(RequestListMode.cashToIssue),
      AttentionType.waitingBillsToVerify => ImprestRoutes.requestList(RequestListMode.billsToVerify),
      AttentionType.closedAwaitingCoveringNote => ImprestRoutes.requestList(RequestListMode.coveringNotes),
      AttentionType.signedReadyForRefill => ImprestRoutes.recoupNew,
      AttentionType.yearEndWarning => ImprestRoutes.statement,
      AttentionType.pendingDuesRequests when ImprestPermissionManager.canHandleCash =>
        ImprestRoutes.requestList(RequestListMode.duesToCollect),
      AttentionType.overdueAdvances when ImprestPermissionManager.canReadReports => ImprestRoutes.register,
      AttentionType.pendingDuesRequests || AttentionType.overdueAdvances when staff =>
        ImprestRoutes.requestList(RequestListMode.all),
      _ => ImprestRoutes.requestList(RequestListMode.mine),
    };
  }

  @override
  Widget build(BuildContext context) {
    return withSemanticsId(
      ImprestIds.homeAttention,
      BlocBuilder<ImprestAttentionCubit, ImprestAttentionState>(
        builder: (context, state) {
          Widget title([int? total]) => Row(children: [
                const Text('Needs your attention', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                if (total != null && total > 0) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text('($total)', style: const TextStyle(fontSize: 13, color: AppColors.textGreyColor)),
                ],
              ]);
          if (state is AttentionLoading || state is AttentionInitial) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              title(),
              const SizedBox(height: AppSpacing.sm),
              const LinearProgressIndicator(),
            ]);
          }
          if (state is AttentionFailure) {
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              title(),
              const SizedBox(height: AppSpacing.sm),
              Text(state.failure.message, style: const TextStyle(fontSize: 13, color: AppColors.textGreyColor)),
            ]);
          }
          final items = (state as AttentionLoaded).items;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title(items.length),
              const SizedBox(height: AppSpacing.sm),
              if (items.isEmpty) const _AllCaughtUp(),
              for (final (i, item) in items.indexed) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                withSemanticsId(
                  ImprestIds.homeAttentionItem(item.type.wire),
                  ImprestAttentionTile(
                    level: item.level,
                    count: item.count,
                    title: item.title,
                    message: item.message,
                    amount: item.amount == null || item.amount == 0 ? null : ImprestFormat.money(item.amount),
                    onTap: () async {
                      await context.push(routeFor(item.type));
                      onReturn?.call();
                    },
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Empty state: a green check badge, "All caught up" (13 w600) and a 12 px
/// grey line, in a bordered box (radius 10, padding 16).
class _AllCaughtUp extends StatelessWidget {
  const _AllCaughtUp();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderColorGrey),
      ),
      child: const Row(children: [
        ImprestIconBadge(icon: Icons.check_circle_outline, color: AppColors.statusAccepted),
        SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('All caught up', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            SizedBox(height: AppSpacing.xxs),
            Text('Nothing is waiting for you.', style: TextStyle(fontSize: 12, color: AppColors.textGreyColor)),
          ]),
        ),
      ]),
    );
  }
}
