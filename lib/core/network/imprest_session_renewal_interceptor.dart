import 'dart:async';

import 'package:dio/dio.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/session/host_session.dart';

/// Renews the Accounting session once when the gateway says it expired.
///
/// The gateway's `access_token` cookie lasts 60 minutes, and only the
/// Accounting host can renew it. On an expired session this asks the host
/// (`PLUGIN_SESSION_EXPIRED`), waits for the next `INIT_SESSION`, then
/// retries the request once. Calls that fail at the same time share one
/// renewal. If the host does not answer, the original error is passed on and
/// the screen shows the usual "session expired" message.
class ImprestSessionRenewalInterceptor extends Interceptor {
  ImprestSessionRenewalInterceptor({
    required Dio dio,
    required HostSessionStore sessionStore,
    required void Function() requestRenewal,
    this.timeout = const Duration(seconds: 15),
    this.cooldown = const Duration(minutes: 1),
    DateTime Function()? clock,
  })  : _dio = dio,
        _sessionStore = sessionStore,
        _requestRenewal = requestRenewal,
        _clock = clock ?? DateTime.now;

  static const _retriedKey = 'imprestSessionRenewed';
  static const _generationKey = 'imprestSessionGeneration';

  final Dio _dio;
  final HostSessionStore _sessionStore;
  final void Function() _requestRenewal;
  final DateTime Function() _clock;
  final Duration timeout;

  /// How long a fresh renewal is trusted. A call sent with that session and
  /// still refused within this time means renewing does not help (for
  /// example the host's own session has ended), so the error is passed on
  /// instead of renewing again. Without this, every reload after a renewal
  /// would ask for another one and the screen would keep loading.
  final Duration cooldown;

  Future<bool>? _renewal;
  int? _renewedGeneration;
  DateTime? _renewedAt;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_generationKey] ??= _sessionStore.generation;
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    if (options.extra[_retriedKey] == true || !isSessionExpired(err)) {
      handler.next(err);
      return;
    }

    // A newer session arrived after this call was sent: just retry it.
    final sentWith = options.extra[_generationKey];
    if (_sentWithFreshRenewal(sentWith)) {
      handler.next(err);
      return;
    }
    final renewed = (sentWith is int && _sessionStore.generation > sentWith) || await (_renewal ??= _renew());
    if (!renewed) {
      handler.next(err);
      return;
    }

    try {
      options.extra[_retriedKey] = true;
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<bool> _renew() async {
    try {
      final next = _sessionStore.nextSession(timeout: timeout);
      _requestRenewal();
      final renewed = await next != null;
      if (renewed) {
        _renewedGeneration = _sessionStore.generation;
        _renewedAt = _clock();
      }
      return renewed;
    } finally {
      _renewal = null;
    }
  }

  bool _sentWithFreshRenewal(Object? sentWith) {
    final renewedAt = _renewedAt;
    return sentWith is int &&
        sentWith == _renewedGeneration &&
        renewedAt != null &&
        _clock().difference(renewedAt) < cooldown;
  }

  /// Whether [err] means the gateway found no valid session.
  static bool isSessionExpired(DioException err) {
    final response = err.response;
    if (response == null) return false;
    final data = response.data;
    final errorCode = data is Map ? data['errorCode']?.toString() : null;

    if (response.statusCode == 401) return true;

    // Backend gap: with no session cookie the gateway lets
    // GET /auth/users/permissions through with an empty X-Auth-User-Id, and
    // UserAuthenticationService answers 400 "The value '' is invalid".
    // Remove once the gateway or UAS answers 401 there.
    final message = data is Map ? data['message']?.toString() ?? '' : '';
    return response.statusCode == 400 &&
        errorCode == 'INVALID_PAYLOAD' &&
        err.requestOptions.path.endsWith(ImprestEndpoints.userPermissions) &&
        message.contains("The value '' is invalid");
  }
}
