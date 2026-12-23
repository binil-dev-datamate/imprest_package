import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:imprest_cash/core/api_error_type.dart';
import 'package:imprest_cash/core/errors/failure.dart';

/// Thin HTTP client for the Imprest API (`/api/v1/imprest`, contract
/// `imprest_frontend_api_contract.md`).
///
/// Repositories call it and get decoded JSON back. Headers common to every
/// call (auth, `X-Branch-Id`) are added by [ImprestHeadersInterceptor]; the
/// `Idempotency-Key` is passed per money write.
class ImprestApiClient {
  ImprestApiClient(this._dio);

  final Dio _dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    final response = await _dio.get<dynamic>(path, queryParameters: _clean(query));
    return response.data;
  }

  Future<dynamic> post(String path, {Object? body, String? idempotencyKey}) async {
    final response = await _dio.post<dynamic>(path, data: body, options: _idempotency(idempotencyKey));
    return response.data;
  }

  Future<dynamic> put(String path, {Object? body, String? idempotencyKey}) async {
    final response = await _dio.put<dynamic>(path, data: body, options: _idempotency(idempotencyKey));
    return response.data;
  }

  Future<dynamic> delete(String path, {Object? body, String? idempotencyKey}) async {
    final response = await _dio.delete<dynamic>(path, data: body, options: _idempotency(idempotencyKey));
    return response.data;
  }

  /// Binary download (voucher PDFs, bill attachments).
  Future<Uint8List> getBytes(String path, {Map<String, dynamic>? query}) async {
    final response = await _dio.get<List<int>>(
      path,
      queryParameters: _clean(query),
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }

  Options? _idempotency(String? key) =>
      key == null ? null : Options(headers: {'Idempotency-Key': key});

  Map<String, dynamic>? _clean(Map<String, dynamic>? query) {
    if (query == null) return null;
    final result = <String, dynamic>{};
    query.forEach((key, value) {
      if (value == null) return;
      if (value is String && value.trim().isEmpty) return;
      result[key] = value is DateTime ? formatApiDate(value) : value;
    });
    return result;
  }
}

/// `YYYY-MM-DD` for `DateOnly` fields.
String formatApiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// Runs [call] and turns transport and contract errors into a [Failure].
///
/// Contract error body: `{ "code": "...", "message": "...", "details": {...} }`.
Future<Either<Failure, T>> guardImprestCall<T>(Future<T> Function() call) async {
  try {
    return Right(await call());
  } on DioException catch (e) {
    return Left(mapDioException(e));
  } on FormatException catch (e) {
    return Left(Failure('Unexpected response from the server: ${e.message}', ApiErrorType.invalidResponse));
  } on TypeError {
    return Left(Failure('Unexpected response from the server.', ApiErrorType.invalidResponse));
  }
}

Failure mapDioException(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return Failure('The server took too long to respond. Please try again.', ApiErrorType.timeout);
    case DioExceptionType.cancel:
      return Failure('The request was cancelled.', ApiErrorType.cancelled);
    case DioExceptionType.connectionError:
      return Failure('Cannot reach the server. Check your connection.', ApiErrorType.networkError);
    default:
      break;
  }

  final status = e.response?.statusCode;
  final data = e.response?.data;
  String? code;
  String? message;
  Map<String, dynamic>? details;
  if (data is Map) {
    code = data['code']?.toString();
    message = data['message']?.toString();
    final rawDetails = data['details'];
    if (rawDetails is Map) details = Map<String, dynamic>.from(rawDetails);
  }

  final type = switch (status) {
    400 => ApiErrorType.badRequest,
    401 => ApiErrorType.unauthorized,
    403 => ApiErrorType.unauthorized,
    404 => ApiErrorType.notFound,
    409 => ApiErrorType.conflict,
    422 => ApiErrorType.validationError,
    _ when status != null && status >= 500 => ApiErrorType.serverError,
    _ => ApiErrorType.unknown,
  };

  final fallback = switch (status) {
    401 => 'Your session has expired. Please sign in again.',
    403 => 'You do not have permission for this action.',
    404 => 'The record was not found.',
    _ => 'Something went wrong. Please try again.',
  };

  // Codes where the user needs a next step rather than the server's text.
  // 401 bodies come from the gateway ("TokenExpired", "InvalidToken").
  final guidance = switch (code) {
    _ when status == 401 => 'Your Accounting session has expired. Close Imprest and sign in to Accounting again.',
    'IDEMPOTENCY_IN_PROGRESS' => 'This action is still being processed. Wait a moment and try again.',
    'CONCURRENCY_CONFLICT' || 'INVALID_STATE_TRANSITION' =>
      'Someone else changed this record. Reload it and try again.${message == null ? '' : ' ($message)'}',
    'BOOKKEEPING_UNAVAILABLE' => 'Accounting is not reachable right now, so nothing was posted. Try again shortly.',
    'COST_CENTER_REQUIRED' =>
      '${message ?? 'A cost centre is needed.'} Ask the requester to choose a department on the request.',
    _ => null,
  };

  return Failure(
    guidance ?? ((message == null || message.isEmpty) ? fallback : message),
    type,
    code: code,
    errorData: {if (code != null) 'errorCode': code, ...?details},
  );
}
