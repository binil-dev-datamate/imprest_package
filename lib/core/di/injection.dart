import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:imprest_cash/core/config/imprest_data_mode.dart';
import 'package:imprest_cash/core/network/imprest_api_client.dart';
import 'package:imprest_cash/core/network/imprest_headers_interceptor.dart';
import 'package:imprest_cash/core/network/imprest_session_renewal_interceptor.dart';
import 'package:imprest_cash/session/host_session_bridge.dart';
import 'package:imprest_cash/core/network/http_adapter.dart';
import 'package:imprest_cash/mock/mock_imprest_adapter.dart';
import 'package:imprest_cash/session/host_session.dart';
import 'package:imprest_cash/shared/widgets/snackbar.dart';
import 'package:injectable/injectable.dart';

import 'injection.config.dart';

final GetIt getIt = GetIt.instance;

/// Registers app-wide singletons, then the generated `@Injectable` graph.
@InjectableInit(initializerName: 'init', preferRelativeImports: true, asExtension: true)
Future<void> configureDependencies(GlobalKey<NavigatorState> navigatorKey) async {
  if (!getIt.isRegistered<GlobalKey<NavigatorState>>()) {
    getIt.registerSingleton<GlobalKey<NavigatorState>>(navigatorKey);
  }
  if (!getIt.isRegistered<NotificationManager>()) {
    getIt.registerLazySingleton<NotificationManager>(() => NotificationManager());
  }
  if (!getIt.isRegistered<HostSessionStore>()) {
    getIt.registerSingleton<HostSessionStore>(HostSessionStore());
  }
  getIt.init();
}

/// Network objects shared by every Imprest repository.
@module
abstract class ImprestNetworkModule {
  @lazySingleton
  Dio dio(HostSessionStore sessionStore) {
    final dio = Dio(
      BaseOptions(
        baseUrl: kImprestGatewayBaseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 60),
        contentType: Headers.jsonContentType,
      ),
    );
    dio.interceptors.add(ImprestHeadersInterceptor(sessionStore));
    if (!imprestUseMockApi) {
      dio.interceptors.add(ImprestSessionRenewalInterceptor(
        dio: dio,
        sessionStore: sessionStore,
        requestRenewal: requestSessionRenewal,
      ));
    }
    // TEMP MOCK: remove with lib/mock/ during backend integration.
    dio.httpClientAdapter = imprestUseMockApi ? MockImprestAdapter() : makeImprestHttpAdapter();
    return dio;
  }

  @lazySingleton
  ImprestApiClient apiClient(Dio dio) => ImprestApiClient(dio);
}
