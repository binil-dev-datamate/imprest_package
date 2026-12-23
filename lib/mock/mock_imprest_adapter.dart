// TEMP MOCK: remove during backend integration.
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:imprest_cash/mock/mock_imprest_server.dart';
import 'package:imprest_cash/mock/mock_lookup_data.dart';
import 'package:imprest_cash/mock/mock_personas.dart';
import 'package:imprest_cash/mock/mock_seed.dart';
import 'package:imprest_cash/mock/mock_voucher_pdf.dart';

/// Dio adapter that answers every call from [MockImprestServer] instead of
/// the network. Interceptors, headers and error mapping still run, so the
/// repositories behave exactly as they will against the real gateway.
class MockImprestAdapter implements HttpClientAdapter {
  MockImprestAdapter({this.latency = const Duration(milliseconds: 250)}) {
    MockImprestServer.seedBuilder = buildSeededMockServer;
  }

  final Duration latency;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final server = MockImprestServer.instance;
    server.glDifference = MockControl.scenario.value == MockScenario.manualJournal ? 250 : 0;

    final headers = options.headers;
    final userId = MockControl.userIdFromAuthHeader((headers['Cookie'] ?? headers['cookie'] ?? headers['Authorization'])?.toString()) ?? 0;
    final branchId = int.tryParse(headers['X-Branch-Id']?.toString() ?? '') ?? mockHeadOfficeBranchId;
    final idempotencyKey = headers['Idempotency-Key']?.toString();

    Object? body = options.data;
    if (body is String && body.isNotEmpty) body = jsonDecode(body);

    final result = server.handle(
      method: options.method.toUpperCase(),
      path: options.uri.path,
      query: options.uri.queryParameters,
      userId: userId,
      branchId: branchId,
      body: body,
      idempotencyKey: idempotencyKey,
    );

    if (result is MockPdfSpec) {
      return _bytes(await buildMockVoucherPdf(result), 'application/pdf');
    }
    final response = result as MockResponse;
    if (response.bytes != null) return _bytes(response.bytes!, response.contentType);
    if (response.status == 204) return ResponseBody.fromString('', 204);
    return ResponseBody.fromString(
      jsonEncode(response.json),
      response.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  ResponseBody _bytes(Uint8List bytes, String contentType) => ResponseBody.fromBytes(
        bytes,
        200,
        headers: {
          Headers.contentTypeHeader: [contentType],
        },
      );

  @override
  void close({bool force = false}) {}
}
