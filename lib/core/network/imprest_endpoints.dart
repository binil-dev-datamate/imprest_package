/// Imprest API routes (contract section 3). All go through ApplicationGateway.
abstract final class ImprestEndpoints {
  static const _base = '/api/v1/imprest';

  // Access (existing Accounting endpoint).
  static const userPermissions = '/api/v1/auth/users/permissions';

  // A. Pool
  static const currentPool = '$_base/pools/current';
  static const pools = '$_base/pools';
  static String pool(int poolId) => '$_base/pools/$poolId';
  static String funding(int poolId) => '$_base/pools/$poolId/funding';
  static String fundingSignature(int poolId) => '$_base/pools/$poolId/funding/signature';

  // B. Policy
  static String policy(int poolId) => '$_base/pools/$poolId/policy';
  static String personLimit(int poolId, int userId) => '$_base/pools/$poolId/person-limits/$userId';

  // C. Pool changes
  static String changes(int poolId) => '$_base/pools/$poolId/changes';
  static String changeDecision(int poolId, int changeId) => '$_base/pools/$poolId/changes/$changeId/decision';

  // D. Requests
  static const requests = '$_base/requests';
  static const myRequests = '$_base/requests/mine';
  static String request(int requestId) => '$_base/requests/$requestId';
  static String issue(int requestId) => '$_base/requests/$requestId/issue';
  static String receipt(int requestId) => '$_base/requests/$requestId/receipt';
  static String closure(int requestId) => '$_base/requests/$requestId/closure';
  static String settleDues(int requestId) => '$_base/requests/$requestId/settle-dues';
  static String coveringNote(int requestId) => '$_base/requests/$requestId/covering-note';

  // E. Bills
  static String requestBills(int requestId) => '$_base/requests/$requestId/bills';
  static String bill(int billId) => '$_base/bills/$billId';
  static String billVerification(int billId) => '$_base/bills/$billId/verification';
  static String billAttachment(int billId, int attachmentId) => '$_base/bills/$billId/attachments/$attachmentId';

  // F. Refills
  static String poolRecoups(int poolId) => '$_base/pools/$poolId/recoups';
  static String recoup(int recoupId) => '$_base/recoups/$recoupId';
  static String cancelRecoup(int recoupId) => '$_base/recoups/$recoupId/cancel';

  // G. Reports and vouchers
  static String statement(int poolId) => '$_base/pools/$poolId/statement';
  static String register(int poolId) => '$_base/pools/$poolId/register';
  static String voucherPdf(String type, int id) => '$_base/vouchers/$type/$id/pdf';

  // Proposed, not yet in the contract (DESIGN.md O8). Agree before integration.
  static String audit(int poolId) => '$_base/pools/$poolId/audit';
  static const attention = '$_base/attention';

  // Accounting endpoints used for dropdowns (API doc 1.1).
  static const accountsSelect = '/api/v1/book-keeping/accounts/select';
  static String booksSelect(int branchId) => '/api/v1/book-keeping/branches/$branchId/books/select';
  static const costCentresSelect = '/api/v1/book-keeping/cost-centers/select';
  static String instrumentsSelect(int companyId) => '/api/v1/book-keeping/$companyId/instruments/select';
  static const usersSelect = '/api/v1/auth/users/select';
}
