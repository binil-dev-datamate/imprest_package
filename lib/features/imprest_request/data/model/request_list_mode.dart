import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';

/// Which requests a list shows. Approval queues are pre-filtered views of
/// the contract's request list (the Approval Engine replaces these later).
enum RequestListMode {
  mine('mine', 'My Requests', null),
  all('all', 'All Requests', null),
  cashToIssue('cash-to-issue', 'Cash to Issue', RequestStatus.pending),
  billsToVerify('bills-to-verify', 'Bills to Check', RequestStatus.issued),
  coveringNotes('covering-notes', 'Covering Notes to Sign', RequestStatus.closed),
  duesToCollect('dues-to-collect', 'Dues to Collect', RequestStatus.closed);

  const RequestListMode(this.slug, this.title, this.fixedStatus);

  final String slug;
  final String title;

  /// Status the queue is locked to; null lets the user filter.
  final RequestStatus? fixedStatus;

  bool get isQueue => fixedStatus != null;

  static RequestListMode fromSlug(String? slug) =>
      RequestListMode.values.firstWhere((m) => m.slug == slug, orElse: () => RequestListMode.mine);

  bool get isAllowed => switch (this) {
        mine => ImprestPermissionManager.canCreateRequest,
        all => ImprestPermissionManager.canReadAllRequests,
        cashToIssue || duesToCollect => ImprestPermissionManager.canHandleCash,
        billsToVerify => ImprestPermissionManager.canVerifyBills,
        coveringNotes => ImprestPermissionManager.canSignCoveringNote,
      };
}
