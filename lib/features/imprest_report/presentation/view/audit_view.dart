import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_report/data/entities/report_entities.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/components/report_date_filters.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/components/report_shell.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view_model/imprest_report_cubit.dart';
import 'package:imprest_cash/shared/components/table_pagination_bar.dart';
import 'package:imprest_cash/shared/imprest/imprest_table.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/dropdown.dart';

/// Audit trail (IMP-13): who did what and when, with old and new values
/// (`GET /pools/{poolId}/audit`).
class AuditView extends StatelessWidget {
  const AuditView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => getIt<ImprestReportCubit>()..loadAudit(), child: const _AuditBody());
}

class _AuditBody extends StatefulWidget {
  const _AuditBody();

  @override
  State<_AuditBody> createState() => _AuditBodyState();
}

class _AuditBodyState extends State<_AuditBody> {
  final _entityFocus = FocusNode();
  final _personFocus = FocusNode();

  /// "System" (0) is the automated overdue check.
  static const _system = 0;

  @override
  void dispose() {
    _entityFocus.dispose();
    _personFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestReportCubit>();
    final people = <int?>[null, _system, ...cubit.auditPeople.map((p) => p.id)];
    String personLabel(int? id) => switch (id) {
          null => 'Everyone',
          _system => 'System',
          _ => cubit.auditPeople.firstWhere((p) => p.id == id).name,
        };
    return ImprestReportShell(
      title: 'Imprest Audit Trail',
      semanticsId: ImprestIds.reportAudit,
      onRetry: cubit.loadAudit,
      canExport: false,
      filters: [
        ReportDateFilters(from: cubit.from, to: cubit.to, onChanged: cubit.setRange),
        SizedBox(
          width: 170,
          child: CustomDropdown<AuditEntityType?>(
            items: const [null, ...AuditEntityType.values],
            value: cubit.auditEntityType,
            focusNode: _entityFocus,
            itemLabel: (e) => e?.label ?? 'All records',
            onChanged: (e) => setState(() => cubit.auditEntityType = e),
          ),
        ),
        SizedBox(
          width: 190,
          child: CustomDropdown<int?>(
            items: people,
            value: people.contains(cubit.auditActorId) ? cubit.auditActorId : null,
            focusNode: _personFocus,
            itemLabel: personLabel,
            onChanged: (id) => setState(() => cubit.auditActorId = id),
          ),
        ),
        withSemanticsId(ImprestIds.reportLoad, AppPrimaryButton(label: 'Show', onPressed: cubit.loadAudit)),
      ],
      content: (context, state) {
        if (state is! AuditLoaded) return null;
        return ImprestTable<AuditEntry>(
          rows: state.page.items,
          columns: [
            ImprestColumn('When', (a) => Text(ImprestFormat.dateTime(a.at))),
            ImprestColumn('Who', (a) => Text(a.actorUserId == _system ? 'System' : a.actorName)),
            ImprestColumn('Action', (a) => Text(a.action)),
            ImprestColumn('Record', (a) => Text('${AuditEntityType.labelOf(a.entityType)} ${a.entityId}')),
            ImprestColumn('Changes', (a) => Tooltip(message: a.changes, child: Text(a.changes, overflow: TextOverflow.ellipsis)),
                flex: 5),
          ],
        );
      },
      footer: (context, state) {
        if (state is! AuditLoaded) return null;
        final p = state.page;
        return TablePaginationBar(
          currentPage: p.page,
          totalPages: p.totalPages,
          totalItems: p.totalCount,
          itemsPerPage: p.limit,
          itemsPerPageOptions: const [25, 50, 100, 200],
          onPageChange: (page) => cubit.loadAudit(page: page),
          onItemsPerPageChange: (limit) => cubit.loadAudit(limit: limit),
          semanticsIdPrefix: ImprestIds.reportAudit,
        );
      },
    );
  }
}
