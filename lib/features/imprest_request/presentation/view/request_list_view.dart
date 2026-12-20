import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/design/app_spacing.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/imprest/imprest_format.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/features/imprest_policy/data/entities/policy_entities.dart';
import 'package:imprest_cash/features/imprest_request/data/entities/request_detail.dart';
import 'package:imprest_cash/features/imprest_request/data/model/request_list_mode.dart';
import 'package:imprest_cash/features/imprest_request/presentation/view_model/imprest_request_cubit.dart';
import 'package:imprest_cash/shared/components/report_filter_bar.dart';
import 'package:imprest_cash/shared/components/report_summary_bar.dart';
import 'package:imprest_cash/shared/components/table_pagination_bar.dart';
import 'package:imprest_cash/shared/imprest/imprest_page.dart';
import 'package:imprest_cash/shared/imprest/imprest_status_chip.dart';
import 'package:imprest_cash/shared/imprest/imprest_table.dart';
import 'package:imprest_cash/shared/widgets/app_empty_state.dart';
import 'package:imprest_cash/shared/widgets/butttons/button.dart';
import 'package:imprest_cash/shared/widgets/custom_error_widget.dart';
import 'package:imprest_cash/shared/widgets/dropdown.dart';
import 'package:imprest_cash/shared/widgets/textfield.dart';

/// Request lists: my requests, all requests and the approval queues.
class RequestListView extends StatelessWidget {
  const RequestListView({super.key, required this.mode});

  final RequestListMode mode;

  @override
  Widget build(BuildContext context) {
    if (!mode.isAllowed) {
      return ImprestPage(
        title: mode.title,
        semanticsId: ImprestIds.requestList(mode.slug),
        body: const AppEmptyState(icon: Icons.lock_outline, title: 'You do not have access to this list'),
      );
    }
    return BlocProvider(create: (_) => getIt<ImprestRequestCubit>()..loadList(mode), child: _RequestListBody(mode: mode));
  }
}

class _RequestListBody extends StatefulWidget {
  const _RequestListBody({required this.mode});
  final RequestListMode mode;

  @override
  State<_RequestListBody> createState() => _RequestListBodyState();
}

class _RequestListBodyState extends State<_RequestListBody> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _statusFocus = FocusNode();

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _statusFocus.dispose();
    super.dispose();
  }

  Future<void> _open(RequestDetail r) async {
    await context.push(ImprestRoutes.requestDetail(r.id));
    if (mounted) context.read<ImprestRequestCubit>().loadList(widget.mode, status: context.read<ImprestRequestCubit>().statusFilter);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImprestRequestCubit>();
    final mode = widget.mode;
    final today = DateTime.now();
    return ImprestPage(
      title: mode.title,
      semanticsId: ImprestIds.requestList(mode.slug),
      actions: [
        if (mode == RequestListMode.mine && ImprestPermissionManager.canCreateRequest)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: AppPrimaryButton(
              label: 'Ask for cash',
              onPressed: () async {
                await context.push(ImprestRoutes.requestNew);
                if (mounted) cubit.loadList(mode, status: cubit.statusFilter);
              },
            ),
          ),
      ],
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReportFilterBar(children: [
              SizedBox(
                width: 280,
                child: withSemanticsId(
                  ImprestIds.requestSearch,
                  CustomTextField(
                    controller: _search,
                    focusNode: _searchFocus,
                    autoFocus: true,
                    hint: 'Search number, person, purpose',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    onChanged: cubit.search,
                  ),
                ),
              ),
              if (!mode.isQueue)
                SizedBox(
                  width: 200,
                  child: withSemanticsId(
                    ImprestIds.requestStatusFilter,
                    BlocBuilder<ImprestRequestCubit, ImprestRequestState>(
                      buildWhen: (_, s) => s is RequestListLoaded,
                      builder: (context, _) => CustomDropdown<RequestStatus?>(
                        items: const [null, ...RequestStatus.filterable],
                        value: cubit.statusFilter,
                        focusNode: _statusFocus,
                        itemLabel: (s) => s?.label ?? 'All statuses',
                        onChanged: (s) => cubit.loadList(mode, status: s),
                      ),
                    ),
                  ),
                ),
              AppOutlinedButton(label: 'Refresh', onPressed: () => cubit.loadList(mode, status: cubit.statusFilter)),
            ]),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: BlocBuilder<ImprestRequestCubit, ImprestRequestState>(
                buildWhen: (_, s) => s is RequestListStates,
                builder: (context, state) {
                  if (state is RequestListFailure) {
                    return CustomErrorWidget(
                        message: state.failure.message, errorType: state.failure.reason, onRetry: () => cubit.loadList(mode));
                  }
                  if (state is! RequestListLoaded) return const Center(child: CircularProgressIndicator());
                  if (state.totalItems == 0) {
                    return AppEmptyState(
                      icon: mode.isQueue ? Icons.inbox_outlined : Icons.receipt_long_outlined,
                      title: mode.isQueue ? 'Nothing waiting' : 'No requests found',
                      body: mode == RequestListMode.mine ? 'Use "Ask for cash" to raise a request.' : null,
                    );
                  }
                  return Column(
                    children: [
                      Expanded(
                        child: ImprestTable<RequestDetail>(
                          rows: state.items,
                          onOpen: _open,
                          rowId: (r) => ImprestIds.requestRow(r.id),
                          columns: [
                            ImprestColumn('Number', (r) => Text(r.number), flex: 2),
                            ImprestColumn('Date', (r) => Text(ImprestFormat.date(r.requestDate)), flex: 2),
                            if (mode != RequestListMode.mine) ImprestColumn('Requested by', (r) => Text(r.requesterName), flex: 2),
                            ImprestColumn('Department', (r) => Text(r.departmentName), flex: 2),
                            ImprestColumn('Purpose', (r) => Text(r.purpose, overflow: TextOverflow.ellipsis), flex: 4),
                            ImprestColumn('Amount', (r) => Text(ImprestFormat.money(r.amount)), numeric: true),
                            if (mode == RequestListMode.duesToCollect)
                              ImprestColumn('Dues', (r) => Text(ImprestFormat.money(r.pendingDues)), numeric: true),
                            ImprestColumn('Status', (r) {
                              final days = r.status == RequestStatus.issued ? r.daysOpen(today) : null;
                              return Row(mainAxisSize: MainAxisSize.min, children: [
                                Flexible(child: ImprestStatusChip.request(r.status)),
                                if (days != null && days > PoolPolicy.defaultSettlementDays)
                                  Tooltip(message: 'Open for $days days', child: const Icon(Icons.schedule, size: 16, color: Colors.orange)),
                              ]);
                            }, flex: 2),
                          ],
                          footer: ReportSummaryBar(cells: [
                            ReportSummaryCell(value: '${state.totalItems} request(s)', flex: 3),
                            ReportSummaryCell(value: 'Total ${ImprestFormat.money(state.total)}', textAlign: TextAlign.end, flex: 2),
                          ]),
                        ),
                      ),
                      TablePaginationBar(
                        currentPage: state.page,
                        totalPages: state.totalPages,
                        totalItems: state.totalItems,
                        itemsPerPage: state.pageSize,
                        itemsPerPageOptions: const [10, 20, 50],
                        onPageChange: cubit.setPage,
                        onItemsPerPageChange: cubit.setPageSize,
                        semanticsIdPrefix: ImprestIds.requestList(mode.slug),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
