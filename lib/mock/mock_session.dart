// TEMP MOCK: remove during backend integration.
import 'package:imprest_cash/mock/mock_lookup_data.dart';
import 'package:imprest_cash/mock/mock_personas.dart';
import 'package:imprest_cash/session/host_session.dart';

/// Builds the session the Accounting host would send in INIT_SESSION, for
/// the chosen mock person and scenario.
HostSession buildMockSession(MockPersona persona, MockScenario scenario) {
  final branchId = scenario == MockScenario.noPool ? mockNewBranchId : mockHeadOfficeBranchId;
  final now = DateTime.now();
  final fy = now.month >= 4 ? now.year : now.year - 1;
  return HostSession(
    companyId: mockCompanyId,
    companyName: 'Datamate Demo Co',
    branchId: branchId,
    branchName: mockBranchNames[branchId]!,
    financialYearId: fy,
    finYear: '$fy-${(fy + 1) % 100}',
    currency: 'INR',
    token: MockControl.tokenFor(persona),
    userId: persona.userId,
    userName: persona.name,
  );
}

/// Applies the current mock person and scenario to [store].
void applyMockSession(HostSessionStore store) =>
    store.apply(buildMockSession(MockControl.persona.value, MockControl.scenario.value));
