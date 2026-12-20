import 'package:dio/browser.dart';
import 'package:dio/dio.dart';

/// On web the browser sends the gateway's `access_token` cookie.
HttpClientAdapter makeImprestHttpAdapter() => BrowserHttpClientAdapter()..withCredentials = true;
