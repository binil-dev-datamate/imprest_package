import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/config/imprest_data_mode.dart';
import 'package:imprest_cash/core/di/injection.dart';
import 'package:imprest_cash/core/router/app_router.dart';
import 'package:imprest_cash/core/testing/automation_semantics.dart';
import 'package:imprest_cash/mock/mock_session.dart';
import 'package:imprest_cash/session/host_session.dart';
import 'package:imprest_cash/session/host_session_bridge.dart';
import 'package:imprest_cash/theme/app_theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  enableAppSemantics();
  await configureDependencies(navigatorKey);

  final sessionStore = getIt<HostSessionStore>();
  startHostSessionBridge(sessionStore);

  // TEMP MOCK: run stand-alone with a sample session when no host sends
  // INIT_SESSION. A real INIT_SESSION from the host replaces it.
  if (kImprestUseMockApi && sessionStore.session == null) applyMockSession(sessionStore);

  runApp(ImprestApp(router: createImprestRouter(navigatorKey: navigatorKey)));
}

class ImprestApp extends StatelessWidget {
  const ImprestApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Imprest Cash',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.accountingTheme,
      routerConfig: router,
    );
  }
}
