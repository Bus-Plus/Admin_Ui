import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

typedef RefreshHandler = Future<void> Function();
typedef SessionExpiredCallback = void Function();

class ApiClient {
  ApiClient._internal(String envKey) {
    final baseUrl = dotenv.env[envKey]?.trim();
    if (baseUrl == null || baseUrl.isEmpty) {
      throw StateError('$envKey must be defined in .env');
    }

    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.extra['withCredentials'] = true;
          handler.next(options);
        },
        onError: (error, handler) async {
          final requestOptions = error.requestOptions;
          final statusCode = error.response?.statusCode;
          final skipRefresh = requestOptions.extra['skipAuthRefresh'] == true;
          final alreadyRetried = requestOptions.extra['retry'] == true;
          final isRefreshRequest = requestOptions.path.contains('/refresh');
          final isAuthRequest = requestOptions.path.contains('/login');

          if (statusCode == 401 &&
              !skipRefresh &&
              !alreadyRetried &&
              !isRefreshRequest &&
              !isAuthRequest) {
            requestOptions.extra['retry'] = true;
            try {
              await _refreshTokens();
              final retryResponse = await _retryRequest(requestOptions);
              return handler.resolve(retryResponse);
            } catch (refreshError) {
              _sessionExpiredCallback?.call();
              return handler.reject(error);
            }
          }

          handler.next(error);
        },
      ),
    );
  }

  static final ApiClient auth = ApiClient._internal('API_AUTH_BASE_URL');
  static final ApiClient admin = ApiClient._internal('API_ADMIN_BASE_URL');
  static final ApiClient bus = ApiClient._internal('API_BUS_BASE_URL');

  late final Dio _dio;
  Dio get client => _dio;

  RefreshHandler? _refreshHandler;
  SessionExpiredCallback? _sessionExpiredCallback;
  Completer<void>? _refreshCompleter;

  void setRefreshHandler(RefreshHandler handler) {
    _refreshHandler = handler;
  }

  void setSessionExpiredCallback(SessionExpiredCallback callback) {
    _sessionExpiredCallback = callback;
  }

  Future<void> _refreshTokens() async {
    if (_refreshHandler == null) {
      throw StateError('Refresh handler is not configured');
    }

    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<void>();

    try {
      await _refreshHandler!();
      _refreshCompleter!.complete();
    } catch (error) {
      _refreshCompleter!.completeError(error);
      rethrow;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<Response<T>> _retryRequest<T>(RequestOptions requestOptions) {
    final headers = Map<String, dynamic>.from(requestOptions.headers);
    headers.remove('Authorization');
    headers.remove('authorization');

    final options = Options(
      method: requestOptions.method,
      headers: headers,
      responseType: requestOptions.responseType,
      contentType: requestOptions.contentType,
      extra: requestOptions.extra,
      followRedirects: requestOptions.followRedirects,
      validateStatus: requestOptions.validateStatus,
      receiveDataWhenStatusError: requestOptions.receiveDataWhenStatusError,
      sendTimeout: requestOptions.sendTimeout,
      receiveTimeout: requestOptions.receiveTimeout,
    );

    return _dio.request<T>(
      requestOptions.path,
      data: requestOptions.data,
      queryParameters: requestOptions.queryParameters,
      options: options,
      cancelToken: requestOptions.cancelToken,
      onSendProgress: requestOptions.onSendProgress,
      onReceiveProgress: requestOptions.onReceiveProgress,
    );
  }
}
