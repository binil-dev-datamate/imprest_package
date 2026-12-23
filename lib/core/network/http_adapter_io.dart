import 'package:dio/dio.dart';

/// Default adapter on Windows; the session cookie is added as a header.
HttpClientAdapter makeImprestHttpAdapter() => HttpClientAdapter();
