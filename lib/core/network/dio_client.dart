import 'dart:async';

import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import 'http_adapter_stub.dart' if (dart.library.io) 'http_adapter_io.dart';

class DioClient {
  final Dio dio;

  DioClient()
      : dio = Dio(
          BaseOptions(
            baseUrl: ApiConstants.baseUrl,
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 45),
            sendTimeout: const Duration(seconds: 30),
            headers: {
              'User-Agent': 'KomikKu/1.0 (Flutter app)',
              'Accept': 'application/json',
            },
          ),
        ) {
    dio.httpClientAdapter = createPlatformAdapter();
    dio.interceptors.add(_MangaDexErrorInterceptor());
    dio.interceptors.add(_RetryInterceptor(dio));
    dio.interceptors.add(LogInterceptor(requestBody: false, responseBody: false));
  }
}

/// MangaDex returns structured error detail in the response body
/// (`{"errors": [{"status":400,"title":"...","detail":"..."}]}`), but Dio's
/// default [DioException.message] for a bad-response error is just a generic
/// "status code of 400" string. This rewrites the message to include the
/// actual reason from the API so it's visible wherever the error is
/// displayed (logs, UI, etc.) without needing to inspect `response.data`
/// separately.
class _MangaDexErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final data = err.response?.data;
    String? details;

    if (data is Map && data['errors'] is List) {
      final errors = data['errors'] as List;
      details = errors
          .whereType<Map>()
          .map((e) => e['detail'] ?? e['title'])
          .where((e) => e != null)
          .join('; ');
    } else if (data != null) {
      // Not the JSON shape MangaDex normally returns - could be an ISP/
      // gateway block page (HTML) disguised behind the same status code.
      // Surface a short raw preview so it's obvious in the UI/logs.
      final raw = data.toString();
      details = 'raw body: ${raw.substring(0, raw.length > 300 ? 300 : raw.length)}';
    }

    if (details != null && details.isNotEmpty) {
      handler.next(
        err.copyWith(
          message: '${err.message ?? 'Request failed'} — $details',
        ),
      );
      return;
    }
    handler.next(err);
  }
}

class _RetryInterceptor extends Interceptor {
  final Dio _dio;
  static const int _maxAttempts = 3;

  _RetryInterceptor(this._dio);

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra['retryAttempt'] as int?) ?? 0;

    final retryable = switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError =>
        true,
      DioExceptionType.badResponse =>
        (err.response?.statusCode ?? 0) >= 500,
      _ => false,
    };

    if (!retryable || attempt >= _maxAttempts) {
      handler.next(err);
      return;
    }

    final nextAttempt = attempt + 1;
    options.extra['retryAttempt'] = nextAttempt;

    await Future<void>.delayed(Duration(seconds: nextAttempt * 2));

    try {
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (newErr) {
      newErr.requestOptions.extra['retryAttempt'] = nextAttempt;
      handler.next(newErr);
    } catch (_) {
      handler.next(err);
    }
  }
}