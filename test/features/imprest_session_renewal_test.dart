import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imprest_cash/core/network/imprest_endpoints.dart';
import 'package:imprest_cash/core/network/imprest_session_renewal_interceptor.dart';
import 'package:imprest_cash/session/host_session.dart';

/// Answers from a queue of (status, body); repeats the last one.
class _QueueAdapter implements HttpClientAdapter {
  _QueueAdapter(this._answers);

  final List<(int, Map<String, dynamic>)> _answers;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final (status, body) = _answers[calls < _answers.length ? calls : _answers.length - 1];
    calls++;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

HostSession _session() => const HostSession(
      companyId: 1,
      companyName: 'Co',
      branchId: 2,
      branchName: 'Br',
      financialYearId: 3,
      finYear: '2026-27',
      currency: 'INR',
      token: '',
      userId: 42,
      userName: 'User',
    );

const _expired = (401, {'message': 'Session expired', 'errorCode': 'INVALID_ACCESS_TOKEN'});
const _ok = (200, {'ok': true});

void main() {
  late HostSessionStore store;
  late int renewalRequests;
  late DateTime now;

  Dio buildDio(_QueueAdapter adapter, {bool hostAnswers = true}) {
    final dio = Dio(BaseOptions(baseUrl: 'http://gateway'))..httpClientAdapter = adapter;
    dio.interceptors.add(ImprestSessionRenewalInterceptor(
      dio: dio,
      sessionStore: store,
      timeout: const Duration(milliseconds: 200),
      clock: () => now,
      requestRenewal: () {
        renewalRequests++;
        if (hostAnswers) Future.microtask(() => store.apply(_session()));
      },
    ));
    return dio;
  }

  setUp(() {
    store = HostSessionStore();
    renewalRequests = 0;
    now = DateTime(2026, 12, 20, 10);
  });

  test('does not renew again when a call made with the fresh session is still refused', () async {
    final adapter = _QueueAdapter([_expired]);
    final dio = buildDio(adapter);

    await expectLater(dio.get<dynamic>('/api/v1/imprest/attention'), throwsA(isA<DioException>()));
    // The screen reloads after the renewal; that call must fail fast, not renew again.
    await expectLater(
      dio.get<dynamic>('/api/v1/imprest/pools/current'),
      throwsA(isA<DioException>().having((e) => e.response?.statusCode, 'status', 401)),
    );

    expect(renewalRequests, 1);
    expect(adapter.calls, 3);
  });

  test('renews again once the cooldown has passed', () async {
    final adapter = _QueueAdapter([_expired, _ok, _expired, _ok]);
    final dio = buildDio(adapter);

    await dio.get<dynamic>('/api/v1/imprest/attention');
    now = now.add(const Duration(minutes: 2));
    final response = await dio.get<dynamic>('/api/v1/imprest/attention');

    expect(response.statusCode, 200);
    expect(renewalRequests, 2);
  });

  test('renews once on 401 and retries the request', () async {
    final adapter = _QueueAdapter([_expired, _ok]);
    final response = await buildDio(adapter).get<dynamic>('/api/v1/imprest/attention');

    expect(response.statusCode, 200);
    expect(renewalRequests, 1);
    expect(adapter.calls, 2);
  });

  test('passes the 401 on when the host does not answer', () async {
    final adapter = _QueueAdapter([_expired]);
    final dio = buildDio(adapter, hostAnswers: false);

    await expectLater(
      dio.get<dynamic>('/api/v1/imprest/attention'),
      throwsA(isA<DioException>().having((e) => e.response?.statusCode, 'status', 401)),
    );
    expect(renewalRequests, 1);
    expect(adapter.calls, 1);
  });

  test('retries only once when the renewed session is also rejected', () async {
    final adapter = _QueueAdapter([_expired, _expired]);

    await expectLater(
      buildDio(adapter).get<dynamic>('/api/v1/imprest/attention'),
      throwsA(isA<DioException>()),
    );
    expect(renewalRequests, 1);
    expect(adapter.calls, 2);
  });

  test('parallel failures share one renewal', () async {
    final adapter = _QueueAdapter([_expired, _expired, _ok]);
    final dio = buildDio(adapter);

    final results = await Future.wait([
      dio.get<dynamic>('/api/v1/imprest/attention'),
      dio.get<dynamic>('/api/v1/imprest/pools/current'),
    ]);

    expect(results.map((r) => r.statusCode), everyElement(200));
    expect(renewalRequests, 1);
  });

  test('treats the empty user id answer on user permissions as expired', () {
    DioException error(String path, String message) => DioException(
          requestOptions: RequestOptions(path: path),
          response: Response<dynamic>(
            requestOptions: RequestOptions(path: path),
            statusCode: 400,
            data: {'message': message, 'errorCode': 'INVALID_PAYLOAD'},
          ),
        );

    expect(
      ImprestSessionRenewalInterceptor.isSessionExpired(
        error(ImprestEndpoints.userPermissions, "The value '' is invalid."),
      ),
      isTrue,
    );
    expect(
      ImprestSessionRenewalInterceptor.isSessionExpired(
        error('/api/v1/imprest/pools', "The value '' is invalid."),
      ),
      isFalse,
    );
    expect(
      ImprestSessionRenewalInterceptor.isSessionExpired(
        error(ImprestEndpoints.userPermissions, 'Amount must be positive.'),
      ),
      isFalse,
    );
  });

  test('nextSession returns null after the timeout', () async {
    expect(await store.nextSession(timeout: const Duration(milliseconds: 50)), isNull);
  });
}
