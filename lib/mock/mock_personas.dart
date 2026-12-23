// TEMP MOCK: remove during backend integration.
//
// Sample people for the mock server. Each one has a different permission
// set so that permission gating and the "not on your own record" rule (R1)
// can be tried by switching person in the app.
import 'package:flutter/foundation.dart';
import 'package:imprest_cash/core/permissions/imprest_permission_manager.dart';

class MockPersona {
  const MockPersona({required this.userId, required this.name, required this.description, required this.permissions});

  final int userId;
  final String name;
  final String description;
  final Set<ImprestPermission> permissions;

  List<String> get permissionNames => permissions.map((p) => p.wireName).toList()..sort();
}

/// Mock data scenarios that change what the server returns.
enum MockScenario {
  normal('Head Office: active pool'),
  noPool('New branch: no pool yet'),
  manualJournal('Manual journal on the advance account');

  const MockScenario(this.label);
  final String label;
}

abstract final class MockPersonas {
  static const financeManager = MockPersona(
    userId: 7,
    name: 'Finance Manager',
    description: 'All Imprest permissions',
    permissions: {...ImprestPermission.values},
  );

  static const custodian = MockPersona(
    userId: 42,
    name: 'Ramesh Kumar',
    description: 'Custodian: issues cash, checks bills, signs covering notes',
    permissions: {
      ImprestPermission.poolRead,
      ImprestPermission.poolUpdate,
      ImprestPermission.policyRead,
      ImprestPermission.requestCreate,
      ImprestPermission.requestRead,
      ImprestPermission.cashCreate,
      ImprestPermission.billApproval,
      ImprestPermission.coveringApproval,
      ImprestPermission.recoupRead,
      ImprestPermission.reportRead,
    },
  );

  static const cashHandler = MockPersona(
    userId: 55,
    name: 'Anita Nair',
    description: 'Cash handler: requests cash, submits bills',
    permissions: {ImprestPermission.requestCreate},
  );

  static const auditor = MockPersona(
    userId: 60,
    name: 'Sanjay Menon',
    description: 'Audit: read-only pool, requests, refills and reports',
    permissions: {
      ImprestPermission.poolRead,
      ImprestPermission.policyRead,
      ImprestPermission.requestRead,
      ImprestPermission.recoupRead,
      ImprestPermission.reportRead,
    },
  );

  static const noAccess = MockPersona(
    userId: 63,
    name: 'Vivek Das',
    description: 'No Imprest permission',
    permissions: {},
  );

  static const all = [financeManager, custodian, cashHandler, auditor, noAccess];

  static MockPersona byId(int userId) => all.firstWhere((p) => p.userId == userId, orElse: () => noAccess);
}

/// Current mock person and scenario, switched from the home screen.
class MockControl {
  MockControl._();

  static final ValueNotifier<MockPersona> persona = ValueNotifier(MockPersonas.financeManager);
  static final ValueNotifier<MockScenario> scenario = ValueNotifier(MockScenario.normal);

  /// Token placed in the mock session; the mock server reads the user from
  /// the `access_token` cookie it travels in.
  static String tokenFor(MockPersona persona) => 'mock-token-${persona.userId}';

  static int? userIdFromAuthHeader(String? header) {
    if (header == null) return null;
    final match = RegExp(r'mock-token-(\d+)').firstMatch(header);
    return match == null ? null : int.tryParse(match.group(1)!);
  }
}
