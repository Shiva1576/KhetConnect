// File: frontend/lib/services/api_client.dart
import 'dart:async';

import 'package:dio/dio.dart';

import 'api_exception.dart';

/// The single place that talks HTTP. Base URL comes from lib/config/app_config.dart.
class ApiClient {
  ApiClient({
    required String baseUrl,
    required Future<void> Function() onUnauthorized,
  })  : _onUnauthorized = onUnauthorized,
        _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 10),
            sendTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
            contentType: 'application/json',
            responseType: ResponseType.json,
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = authToken;
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (err, handler) {
          // 401 on a request that carried a token = expired/invalid session.
          if (err.response?.statusCode == 401 &&
              err.requestOptions.headers.containsKey('Authorization')) {
            unawaited(_onUnauthorized());
          }
          handler.next(err);
        },
      ),
    );
  }

  final Dio _dio;
  final Future<void> Function() _onUnauthorized;

  /// Set by the auth provider after login / on app start; null = logged out.
  String? authToken;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> _send(
      String method,
      String path, {
        Object? body,
        Map<String, dynamic>? query,
      }) async {
    try {
      final res = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method),
      );
      return res.data;
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  ApiException _toApiException(DioException e) {
    final status = e.response?.statusCode;
    if (status == null) {
      return ApiException(ApiErrorKind.network, null, e.message ?? 'Network error');
    }

    var message = 'Request failed ($status)';
    final data = e.response?.data;
    if (data is Map && data['detail'] is String) {
      message = data['detail'] as String;
    } else if (data is Map && data['detail'] is List) {
      final list = data['detail'] as List;
      if (list.isNotEmpty && list.first is Map) {
        message = (list.first as Map)['msg']?.toString() ?? message;
      }
    }

    final kind = switch (status) {
      400 => ApiErrorKind.badRequest,
      401 => ApiErrorKind.unauthorized,
      422 => ApiErrorKind.validation,
      429 => ApiErrorKind.tooManyRequests,
      >= 500 => ApiErrorKind.server,
      _ => ApiErrorKind.other,
    };
    return ApiException(kind, status, message);
  }
}