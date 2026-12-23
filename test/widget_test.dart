import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imprest_cash/core/config/imprest_data_mode.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/main.dart';
import 'package:imprest_cash/mock/mock_imprest_server.dart';
import 'package:imprest_cash/mock/mock_personas.dart';
import 'package:imprest_cash/mock/mock_session.dart';
import 'package:imprest_cash/session/host_session.dart';

/// Home menu gating (IMP-00) against the mock server.
void main() {
  Future<void> pumpHome(WidgetTester tester, MockPersona persona, {MockScenario scenario = MockScenario.normal}) async {
    imprestUseMockApi = true;
    await getIt.reset();
    MockImprestServer.reset();
    MockControl.persona.value = persona;
    MockControl.scenario.value = scenario;
    await configureDependencies(navigatorKey);
    applyMockSession(getIt<HostSessionStore>());
    await tester.binding.setSurfaceSize(const Size(1600, 1000));
    await tester.pumpWidget(ImprestApp(router: createImprestRouter(navigatorKey: navigatorKey)));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('finance manager sees every menu section', (tester) async {
    await pumpHome(tester, MockPersonas.financeManager);
    for (final section in ['Pool', 'Requests', 'Approvals', 'Refill', 'Reports']) {
      expect(find.text(section), findsWidgets, reason: section);
    }
    expect(find.text('Set up pool'), findsNothing, reason: 'pool already exists');
    expect(find.text('Needs your attention'), findsOneWidget);
    expect(find.text('Pool balance'), findsOneWidget);
  });

  testWidgets('cash handler sees only their requests', (tester) async {
    await pumpHome(tester, MockPersonas.cashHandler);
    expect(find.text('Ask for cash'), findsOneWidget);
    expect(find.text('My Requests'), findsOneWidget);
    expect(find.text('Approvals'), findsNothing);
    expect(find.text('Reports'), findsNothing);
    expect(find.text('Pool balance'), findsNothing);
  });

  testWidgets('user without Imprest permissions sees the no-access message', (tester) async {
    await pumpHome(tester, MockPersonas.noAccess);
    expect(find.text('You do not have access to Imprest'), findsOneWidget);
  });

  testWidgets('new branch without a pool offers pool setup', (tester) async {
    await pumpHome(tester, MockPersonas.financeManager, scenario: MockScenario.noPool);
    expect(find.text('Set up pool'), findsOneWidget);
  });
}
