import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/features/imprest_bill/data/entities/bill_entities.dart';
import 'package:imprest_cash/features/imprest_bill/presentation/view/bill_entry_view.dart';
import 'package:imprest_cash/features/imprest_policy/presentation/view/policy_view.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view/pool_changes_view.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view/pool_overview_view.dart';
import 'package:imprest_cash/features/imprest_pool/presentation/view/pool_setup_view.dart';
import 'package:imprest_cash/features/imprest_recoup/presentation/view/new_recoup_view.dart';
import 'package:imprest_cash/features/imprest_recoup/presentation/view/recoup_detail_view.dart';
import 'package:imprest_cash/features/imprest_recoup/presentation/view/recoup_list_view.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/audit_view.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/controls_view.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/register_view.dart';
import 'package:imprest_cash/features/imprest_report/presentation/view/statement_view.dart';
import 'package:imprest_cash/features/imprest_request/data/model/request_list_mode.dart';
import 'package:imprest_cash/features/imprest_request/presentation/view/new_request_view.dart';
import 'package:imprest_cash/features/imprest_request/presentation/view/request_detail_view.dart';
import 'package:imprest_cash/features/imprest_request/presentation/view/request_list_view.dart';
import 'package:imprest_cash/features/imprest_voucher/presentation/view/voucher_viewer_view.dart';
import 'package:imprest_cash/home/home_view.dart';

/// Named paths for the Imprest app.
abstract final class ImprestRoutes {
  static const home = '/';

  // Pool
  static const pool = '/pool';
  static const poolSetup = '/pool/setup';
  static const poolChanges = '/pool/changes';
  static const poolPolicy = '/pool/policy';

  // Requests and approvals
  static const requestNew = '/requests/new';
  static String requestList(RequestListMode mode) => '/requests/list/${mode.slug}';
  static String requestDetail(int id) => '/requests/$id';
  /// [earliest] is the first allowed bill date: the request's issue date,
  /// or its request date (API doc 0.C.8).
  static String billNew(int requestId, {DateTime? earliest}) => '/requests/$requestId/bills/new${_from(earliest)}';
  static String billEdit(int requestId, {DateTime? earliest}) => '/requests/$requestId/bills/edit${_from(earliest)}';
  static String _from(DateTime? d) => d == null ? '' : '?from=${formatApiDate(d)}';

  // Refill
  static const recoups = '/refill';
  static const recoupNew = '/refill/new';
  static String recoupDetail(int id) => '/refill/$id';

  // Reports
  static const statement = '/reports/statement';
  static const register = '/reports/register';
  static const controls = '/reports/controls';
  static const audit = '/reports/audit';

  // Vouchers and attachments
  static String voucher(VoucherType type, int id) => '/voucher/${type.wire}/$id';
  static String attachment(int billId, int attachmentId) => '/attachment/$billId/$attachmentId';
}

DateTime? _fromDate(GoRouterState state) => DateTime.tryParse(state.uri.queryParameters['from'] ?? '');

int _id(GoRouterState state, String name) => int.tryParse(state.pathParameters[name] ?? '') ?? 0;

GoRouter createImprestRouter({GlobalKey<NavigatorState>? navigatorKey}) {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: ImprestRoutes.home,
    routes: [
      GoRoute(path: ImprestRoutes.home, builder: (_, __) => const HomeView()),
      GoRoute(path: ImprestRoutes.pool, builder: (_, __) => const PoolOverviewView()),
      GoRoute(path: ImprestRoutes.poolSetup, builder: (_, __) => const PoolSetupView()),
      GoRoute(path: ImprestRoutes.poolChanges, builder: (_, __) => const PoolChangesView()),
      GoRoute(path: ImprestRoutes.poolPolicy, builder: (_, __) => const PolicyView()),
      GoRoute(path: ImprestRoutes.requestNew, builder: (_, __) => const NewRequestView()),
      GoRoute(
        path: '/requests/list/:mode',
        builder: (_, state) => RequestListView(mode: RequestListMode.fromSlug(state.pathParameters['mode'])),
      ),
      GoRoute(path: '/requests/:id', builder: (_, state) => RequestDetailView(requestId: _id(state, 'id'))),
      GoRoute(
        path: '/requests/:id/bills/new',
        builder: (_, state) => BillEntryView(requestId: _id(state, 'id'), earliestDate: _fromDate(state)),
      ),
      GoRoute(
        path: '/requests/:id/bills/edit',
        builder: (_, state) => BillEntryView(
            requestId: _id(state, 'id'), bill: state.extra is Bill ? state.extra! as Bill : null, earliestDate: _fromDate(state)),
      ),
      GoRoute(path: ImprestRoutes.recoups, builder: (_, __) => const RecoupListView()),
      GoRoute(path: ImprestRoutes.recoupNew, builder: (_, __) => const NewRecoupView()),
      GoRoute(path: '/refill/:id', builder: (_, state) => RecoupDetailView(recoupId: _id(state, 'id'))),
      GoRoute(path: ImprestRoutes.statement, builder: (_, __) => const StatementView()),
      GoRoute(path: ImprestRoutes.register, builder: (_, __) => const RegisterView()),
      GoRoute(path: ImprestRoutes.controls, builder: (_, __) => const ControlsView()),
      GoRoute(path: ImprestRoutes.audit, builder: (_, __) => const AuditView()),
      GoRoute(
        path: '/voucher/:type/:id',
        builder: (_, state) => VoucherViewerView.voucher(
          type: VoucherType.values.firstWhere((t) => t.wire == state.pathParameters['type'], orElse: () => VoucherType.funding),
          id: _id(state, 'id'),
        ),
      ),
      GoRoute(
        path: '/attachment/:billId/:attachmentId',
        builder: (_, state) => VoucherViewerView.attachment(
          billId: _id(state, 'billId'),
          attachmentId: _id(state, 'attachmentId'),
          title: state.extra is String ? state.extra! as String : 'Bill attachment',
        ),
      ),
    ],
  );
}
