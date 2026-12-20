/// The 15 Imprest permissions (contract 1.2, constants 175–189).
enum ImprestPermission {
  poolRead('imprestpool.read'),
  poolCreate('imprestpool.create'),
  poolUpdate('imprestpool.update'),
  poolApproval('imprestpool.approval'),
  policyRead('imprestpolicy.read'),
  policyUpdate('imprestpolicy.update'),
  requestCreate('imprestrequest.create'),
  requestRead('imprestrequest.read'),
  cashCreate('imprestcash.create'),
  billApproval('imprestbill.approval'),
  coveringApproval('imprestcovering.approval'),
  recoupRead('imprestrecoup.read'),
  recoupCreate('imprestrecoup.create'),
  recoupDelete('imprestrecoup.delete'),
  reportRead('imprestreport.read');

  const ImprestPermission(this.wireName);

  /// Lowercase name as returned by `GET /api/v1/auth/users/permissions`.
  final String wireName;
}

/// Holds the signed-in user's Imprest permissions, like accounting_package's
/// `PermissionManager`. It only hides actions; the server always re-checks.
class ImprestPermissionManager {
  ImprestPermissionManager._();

  static final Set<ImprestPermission> _granted = {};
  static final Set<String> _names = {};

  static void load(Iterable<String> permissionNames) {
    _granted.clear();
    _names.clear();
    for (final name in permissionNames) {
      final normalised = name.trim().toLowerCase();
      _names.add(normalised);
      for (final p in ImprestPermission.values) {
        if (p.wireName == normalised) _granted.add(p);
      }
    }
  }

  static bool has(ImprestPermission permission) => _granted.contains(permission);

  static bool hasAny(Iterable<ImprestPermission> permissions) => permissions.any(_granted.contains);

  static bool get hasAnyImprestPermission => _granted.isNotEmpty;

  static Set<String> get grantedNames => Set.unmodifiable(_names);

  // Convenience checks used by menus and screens.
  static bool get canReadPool => has(ImprestPermission.poolRead);
  static bool get canCreatePool => has(ImprestPermission.poolCreate);
  static bool get canRequestPoolChange => has(ImprestPermission.poolUpdate);
  static bool get canApprovePoolChange => has(ImprestPermission.poolApproval);
  static bool get canReadPolicy => has(ImprestPermission.policyRead);
  static bool get canUpdatePolicy => has(ImprestPermission.policyUpdate);
  static bool get canCreateRequest => has(ImprestPermission.requestCreate);
  static bool get canReadAllRequests => has(ImprestPermission.requestRead);
  static bool get canHandleCash => has(ImprestPermission.cashCreate);
  static bool get canVerifyBills => has(ImprestPermission.billApproval);
  static bool get canSignCoveringNote => has(ImprestPermission.coveringApproval);
  static bool get canReadRecoups => has(ImprestPermission.recoupRead);
  static bool get canCreateRecoup => has(ImprestPermission.recoupCreate);
  static bool get canCancelRecoup => has(ImprestPermission.recoupDelete);
  static bool get canReadReports => has(ImprestPermission.reportRead);

  /// Who may open a request's detail (contract: any of these, or the owner).
  static bool get canOpenAnyRequest => hasAny(const [
        ImprestPermission.requestRead,
        ImprestPermission.cashCreate,
        ImprestPermission.billApproval,
        ImprestPermission.coveringApproval,
      ]);
}
