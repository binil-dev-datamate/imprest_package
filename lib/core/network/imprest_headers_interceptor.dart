import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:imprest_cash/session/host_session.dart';

/// Adds the headers every Imprest call needs (API doc section 1.1).
///
/// - `X-Branch-Id`: the branch selected in the Accounting host.
/// - Session: ApplicationGateway reads only the `access_token` cookie.
///   On web the browser sends that cookie itself (the adapter sets
///   `withCredentials`, and browsers forbid a `Cookie` header). On Windows
///   there is no browser cookie, so the token the host sends in
///   `INIT_SESSION` is sent as the `access_token` cookie, the same cookie
///   Accounting's desktop client keeps in its cookie jar.
class ImprestHeadersInterceptor extends Interceptor {
  ImprestHeadersInterceptor(this._sessionStore);

  final HostSessionStore _sessionStore;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final session = _sessionStore.session;
    if (session != null) {
      options.headers['X-Branch-Id'] = session.branchId.toString();
      if (!kIsWeb && session.token.isNotEmpty) {
        options.headers['Cookie'] = 'access_token=${session.token}';
      }
    }
    options.headers['Accept'] = 'application/json';
    handler.next(options);
  }
}
