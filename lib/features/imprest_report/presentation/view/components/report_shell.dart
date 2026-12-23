import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view_model/imprest_report_cubit.dart';
import 'package:imprest_cash/session/host_session.dart';
import 'package:imprest_cash/shared/components/report_filter_bar.dart';
import 'package:imprest_cash/shared/components/report_scaffold.dart';
import 'package:imprest_cash/shared/imprest/imprest_feedback.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/widgets/appbar.dart';
import 'package:imprest_cash/shared/widgets/app_empty_state.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:imprest_cash/shared/wrappers/escape_pop_wrapper_v2.dart';
import 'package:printing/printing.dart';

/// ReportScaffold wiring shared by the four Imprest reports: filter bar,
/// export and print (Alt + E / Alt + P), loading and error states.
class ImprestReportShell extends StatelessWidget {
  const ImprestReportShell({
    super.key,
    required this.title,
    required this.semanticsId,
    required this.filters,
    required this.onRetry,
    required this.content,
    this.canExport = true,
    this.footer,
  });

  final String title;
  final String semanticsId;
  final List<Widget> filters;
  final VoidCallback onRetry;
  final Widget? Function(BuildContext context, ImprestReportState state) content;
  final bool canExport;
  final Widget? Function(BuildContext context, ImprestReportState state)? footer;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestReportCubit>();
    final session = GetIt.I<HostSessionStore>();
    return BlocListener<ImprestReportCubit, ImprestReportState>(
      listener: (context, state) async {
        if (state is ReportExported) showImprestSuccess(context, state.message);
        if (state is ReportExportFailure) showImprestFailure(context, state.failure);
        if (state is ReportPrintReady) await Printing.layoutPdf(onLayout: (_) async => state.bytes, name: state.title);
      },
      child: EscapePoppableWrapperV2(
        groupedShortcuts: canExport
            ? {
                ...ImprestPage.altShortcut(LogicalKeyboardKey.keyE, cubit.exportCsv),
                ...ImprestPage.altShortcut(LogicalKeyboardKey.keyP, cubit.print),
              }
            : const {},
        child: withSemanticsId(
          semanticsId,
          ReportScaffold(
            appBar: AppCustomAppbar(
              title: title,
              sessionLabel: session.sessionLabel,
              actions: [
                if (canExport) ...[
                  withSemanticsId(
                    ImprestIds.reportExportCsv,
                    IconButton(tooltip: 'Export CSV (Alt + E)', icon: const Icon(Icons.download_outlined), onPressed: cubit.exportCsv),
                  ),
                  withSemanticsId(
                    ImprestIds.reportPrint,
                    IconButton(tooltip: 'Print (Alt + P)', icon: const Icon(Icons.print_outlined), onPressed: cubit.print),
                  ),
                ],
              ],
            ),
            filterBar: ReportFilterBar(children: filters),
            body: BlocBuilder<ImprestReportCubit, ImprestReportState>(
              buildWhen: (_, s) => s is ReportLoadStates,
              builder: (context, state) {
                if (state is ReportFailure) {
                  return CustomErrorWidget(message: state.failure.message, errorType: state.failure.reason, onRetry: onRetry);
                }
                if (state is ReportLoading || state is ReportInitial) return const Center(child: CircularProgressIndicator());
                return content(context, state) ?? const AppEmptyState(
                    icon: Icons.inbox_outlined, title: 'Nothing to show', body: 'Try another date range or filter.');
              },
            ),
            footer: footer == null
                ? null
                : BlocBuilder<ImprestReportCubit, ImprestReportState>(
                    buildWhen: (_, s) => s is ReportLoadStates,
                    builder: (context, state) => footer!(context, state) ?? const SizedBox.shrink(),
                  ),
          ),
        ),
      ),
    );
  }
}
