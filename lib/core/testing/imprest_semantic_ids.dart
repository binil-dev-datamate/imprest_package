/// Stable automation IDs for Imprest screens, following the
/// `{section}.{feature}.{screen}.{control}` pattern used in accounting_package.
/// Keep IDs stable: tests and the Hybrid automation suite depend on them.
abstract final class ImprestIds {
  static const _root = 'imprest';

  // Home
  static const homeMenu = '$_root.home.menu';
  static const homeBalance = '$_root.home.balance';
  static const homeAttention = '$_root.home.attention';
  static const homeMockPanel = '$_root.home.mock_panel';
  static String homeAttentionItem(String kind) => '$_root.home.attention.$kind';

  // Pool
  static const poolOverview = '$_root.pool.overview';
  static const poolSetupForm = '$_root.pool.setup.form';
  static const poolSetupName = '$_root.pool.setup.name';
  static const poolSetupAmount = '$_root.pool.setup.fixed_amount';
  static const poolSetupCustodian = '$_root.pool.setup.custodian';
  static const poolSetupAdvance = '$_root.pool.setup.advance_account';
  static const poolSetupFundingBook = '$_root.pool.setup.funding_book';
  static const poolSetupRefillBook = '$_root.pool.setup.refill_book';
  static const poolSetupAccounts = '$_root.pool.setup.expense_accounts';
  static const poolSetupSave = '$_root.pool.setup.save';
  static const poolFund = '$_root.pool.overview.fund';
  static const poolSign = '$_root.pool.overview.sign';
  static const poolFundingVoucher = '$_root.pool.overview.fundingVoucher';
  static const poolChanges = '$_root.pool.changes.list';
  static const poolChangeNew = '$_root.pool.changes.new';
  static const poolChangeSave = '$_root.pool.changes.save';
  static String poolChangeApprove(int id) => '$_root.pool.changes.approve.$id';
  static String poolChangeReject(int id) => '$_root.pool.changes.reject.$id';

  // Policy
  static const policyForm = '$_root.pool.policy.form';
  static const policyPerExpense = '$_root.pool.policy.per_expense_limit';
  static const policyPerPerson = '$_root.pool.policy.default_person_limit';
  static const policyLowCash = '$_root.pool.policy.low_cash_percent';
  static const policyDueDays = '$_root.pool.policy.settlement_days';
  static const policyFullCycle = '$_root.pool.policy.full_cycle';
  static const policySave = '$_root.pool.policy.save';
  static const policyAddLimit = '$_root.pool.policy.person_limit.add';

  // Requests
  static const requestNewForm = '$_root.requests.new.form';
  static const requestAmount = '$_root.requests.new.amount';
  static const requestPurpose = '$_root.requests.new.purpose';
  static const requestDepartment = '$_root.requests.new.department';
  static const requestPlace = '$_root.requests.new.place';
  static const requestSave = '$_root.requests.new.save';
  static String requestList(String mode) => '$_root.requests.$mode.list';
  static String requestRow(int id) => '$_root.requests.list.row.$id';
  static const requestStatusFilter = '$_root.requests.list.status_filter';
  static const requestSearch = '$_root.requests.list.search';
  static const requestDetail = '$_root.requests.detail';
  static String requestAction(String action) => '$_root.requests.detail.$action';

  // Bills
  static const billForm = '$_root.bills.entry.form';
  static const billNumber = '$_root.bills.entry.bill_number';
  static const billDate = '$_root.bills.entry.bill_date';
  static const billUsage = '$_root.bills.entry.usage';
  static const billPlace = '$_root.bills.entry.place';
  static String billLineDescription(int i) => '$_root.bills.entry.line.$i.description';
  static String billLineAmount(int i) => '$_root.bills.entry.line.$i.amount';
  static const billAddLine = '$_root.bills.entry.add_line';
  static const billAttach = '$_root.bills.entry.attach';
  static const billCertified = '$_root.bills.entry.certified';
  static const billPaper = '$_root.bills.entry.paper_bill';
  static const billSave = '$_root.bills.entry.save';
  static String billRow(int id) => '$_root.bills.list.row.$id';
  static const billVerifyAccept = '$_root.bills.verify.accept';
  static const billVerifyReturn = '$_root.bills.verify.return';

  // Refill
  static const recoupList = '$_root.refill.list';
  static const recoupNewForm = '$_root.refill.new.form';
  static const recoupSave = '$_root.refill.new.save';
  static String recoupRow(int id) => '$_root.refill.list.row.$id';
  static const recoupCancel = '$_root.refill.detail.cancel';

  // Reports
  static const reportStatement = '$_root.reports.statement';
  static const reportRegister = '$_root.reports.register';
  static const reportControls = '$_root.reports.controls';
  static const reportAudit = '$_root.reports.audit';
  static const reportFromDate = '$_root.reports.filter.from_date';
  static const reportToDate = '$_root.reports.filter.to_date';
  static const reportLoad = '$_root.reports.filter.load';
  static const reportExportCsv = '$_root.reports.export_csv';
  static const reportPrint = '$_root.reports.print';

  // Vouchers
  static const voucherViewer = '$_root.voucher.viewer';
  static const voucherPrint = '$_root.voucher.print';
  static const voucherDownload = '$_root.voucher.download';

  // Dialogs
  static const dialogConfirm = '$_root.dialog.confirm';
  static const dialogCancel = '$_root.dialog.cancel';
  static const dialogClose = '$_root.dialog.close';
  static const dialogRemarks = '$_root.dialog.remarks';
  static const dialogAmount = '$_root.dialog.amount';

  // Shared pickers
  static const pickerSearch = '$_root.picker.search';
}
