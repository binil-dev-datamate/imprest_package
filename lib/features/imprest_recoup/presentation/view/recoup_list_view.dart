import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/features/imprest_recoup/data/entities/recoup_entities.dart';
import 'package:imprest_cash/features/imprest_recoup/presentation/view_model/imprest_recoup_cubit.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/shared/imprest/imprest_table.dart';
import 'package:imprest_cash/shared/widgets/app_empty_state.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';

/// Refill history (IMP-10/11).
class RecoupListView extends StatelessWidget {
  const RecoupListView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => getIt<ImprestRecoupCubit>()..loadList(), child: const _RecoupListBody());
}

class _RecoupListBody extends StatelessWidget {
  const _RecoupListBody();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestRecoupCubit>();
    Future<void> open(String route) async {
      await context.push(route);
      cubit.loadList();
    }

    return ImprestPage(
      title: 'Refills',
      semanticsId: ImprestIds.recoupList,
      actions: [
        if (ImprestPermissionManager.canCreateRecoup)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: AppPrimaryButton(label: 'New refill', onPressed: () => open(ImprestRoutes.recoupNew)),
          ),
      ],
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: BlocBuilder<ImprestRecoupCubit, ImprestRecoupState>(
          buildWhen: (_, s) => s is RecoupLoadStates,
          builder: (context, state) {
            if (state is RecoupLoadFailure) {
              return CustomErrorWidget(message: state.failure.message, errorType: state.failure.reason, onRetry: cubit.loadList);
            }
            if (state is! RecoupListLoaded) return const Center(child: CircularProgressIndicator());
            if (state.recoups.isEmpty) {
              return const AppEmptyState(
                icon: Icons.replay,
                title: 'No refills yet',
                body: 'A refill pays the pool back for the bills in signed invoices. Use New refill once a covering note is signed.',
              );
            }
            final p = cubit.pool?.decimalPrecision ?? 2;
            return ImprestTable<Recoup>(
              rows: state.recoups,
              rowId: (r) => ImprestIds.recoupRow(r.id),
              onOpen: (r) => open(ImprestRoutes.recoupDetail(r.id)),
              columns: [
                ImprestColumn('Number', (r) => Text(r.number)),
                ImprestColumn('Date', (r) => Text(ImprestFormat.date(r.refillDate))),
                ImprestColumn('Type', (r) => Text(r.type.label), flex: 1),
                ImprestColumn('Book', (r) => Text('${r.bookName} (${r.bookType.label})'), flex: 3),
                ImprestColumn('Invoices', (r) => Text('${r.includedRequestCount}'), flex: 1, numeric: true),
                ImprestColumn('Amount', (r) => Text(ImprestFormat.money(r.amount, precision: p)), numeric: true),
                ImprestColumn('Journal', (r) => Text(ImprestFormat.text(r.accountingVoucherNumber))),
                ImprestColumn('Status', (r) => ImprestStatusChip.recoup(r.status)),
              ],
            );
          },
        ),
      ),
    );
  }
}
