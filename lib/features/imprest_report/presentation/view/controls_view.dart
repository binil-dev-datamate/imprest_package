import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view/components/pool_balance_card.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/components/report_shell.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view_model/imprest_report_cubit.dart';
import 'package:imprest_cash/shared/components/adaptive_layout.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/theme/colors.dart';

/// Controls (IMP-13): the checks an auditor runs on the pool. Uses the
/// pool, statement and attention alerts (the backend has no controls endpoint).
class ControlsView extends StatelessWidget {
  const ControlsView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => getIt<ImprestReportCubit>()..loadControls(), child: const _ControlsBody());
}

class _ControlsBody extends StatelessWidget {
  const _ControlsBody();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestReportCubit>();
    return ImprestReportShell(
      title: 'Imprest Controls',
      semanticsId: ImprestIds.reportControls,
      onRetry: cubit.loadControls,
      canExport: false,
      filters: [AppOutlinedButton(label: 'Run checks again', onPressed: cubit.loadControls)],
      content: (context, state) {
        if (state is! ControlsLoaded) return null;
        final checks = Column(
          children: [
            for (final c in state.checks)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(border: Border.all(color: AppColors.borderColorGrey), borderRadius: BorderRadius.circular(6)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 90, child: ImprestStatusChip.level(c.level)),
                  const Gap(AppSpacing.md),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(c.detail),
                    ]),
                  ),
                  if (c.amount != null) Text(ImprestFormat.money(c.amount)),
                ]),
              ),
          ],
        );
        return SingleChildScrollView(
          child: AdaptiveLayout.split(
            compact: (_) => Column(children: [PoolBalanceCard(pool: state.pool), const Gap(AppSpacing.lg), checks]),
            regular: (_) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: checks),
              const Gap(AppSpacing.xl),
              SizedBox(width: 340, child: PoolBalanceCard(pool: state.pool)),
            ]),
          ),
        );
      },
    );
  }
}
