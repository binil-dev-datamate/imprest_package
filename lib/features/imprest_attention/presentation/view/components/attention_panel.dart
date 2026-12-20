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
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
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
    final theme = Theme.of(context);
    return withSemanticsId(
      ImprestIds.homeAttention,
      BlocBuilder<ImprestAttentionCubit, ImprestAttentionState>(
        builder: (context, state) {
          final title = Text('Needs your attention', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold));
          if (state is AttentionLoading || state is AttentionInitial) {
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, const LinearProgressIndicator()]);
          }
          if (state is AttentionFailure) {
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              title,
              Text(state.failure.message, style: const TextStyle(color: AppColors.textGreyColor)),
            ]);
          }
          final items = (state as AttentionLoaded).items;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              title,
              const SizedBox(height: AppSpacing.sm),
              if (items.isEmpty) const Text('Nothing is waiting for you.', style: TextStyle(color: AppColors.textGreyColor)),
              for (final item in items)
                withSemanticsId(
                  ImprestIds.homeAttentionItem(item.type.wire),
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(radius: 14, child: Text('${item.count}', style: const TextStyle(fontSize: 12))),
                    title: Text(item.title),
                    subtitle: Text(item.amount == null || item.amount == 0 ? item.message : '${item.message} (${ImprestFormat.money(item.amount)})'),
                    trailing: ImprestStatusChip.level(item.level),
                    onTap: () async {
                      await context.push(routeFor(item.type));
                      onReturn?.call();
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
