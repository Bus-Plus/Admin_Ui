import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_client.dart';

typedef VoidCallback = void Function();

class AuthUser {
  final int userId;
  final String username;
  final String role;

  AuthUser({required this.userId, required this.username, required this.role});

  factory AuthUser.fromJwt(String accessToken) {
    final parts = accessToken.split('.');
    if (parts.length != 3) {
      throw FormatException('Invalid access token');
    }

    final payload = base64Url.normalize(parts[1]);
    final payloadString = utf8.decode(base64Url.decode(payload));
    final payloadJson = json.decode(payloadString) as Map<String, dynamic>;

    final rawUserId = payloadJson['userId'];
    final userId = rawUserId is int
        ? rawUserId
        : rawUserId is String
        ? int.tryParse(rawUserId) ?? 0
        : 0;

    return AuthUser(
      userId: userId,
      username: payloadJson['sub'] as String? ?? '',
      role: payloadJson['role'] as String? ?? '',
    );
  }
}

class AuthService {
  AuthService._internal() {
    _authClient.setRefreshHandler(_performTokenRefresh);
    _authClient.setSessionExpiredCallback(() {
      onSessionExpired?.call();
    });

    _adminClient.setRefreshHandler(_performTokenRefresh);
    _adminClient.setSessionExpiredCallback(() {
      onSessionExpired?.call();
    });

    _busClient.setRefreshHandler(_performTokenRefresh);
    _busClient.setSessionExpiredCallback(() {
      onSessionExpired?.call();
    });

    _attachAuthorizationHeader(_authClient);
    _attachAuthorizationHeader(_adminClient);
    _attachAuthorizationHeader(_busClient);
  }

  void _attachAuthorizationHeader(ApiClient client) {
    client.client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_currentAccessToken != null &&
              options.headers['Authorization'] == null) {
            options.headers['Authorization'] = 'Bearer $_currentAccessToken';
          }
          handler.next(options);
        },
      ),
    );
  }

  static final AuthService instance = AuthService._internal();

  final ApiClient _authClient = ApiClient.auth;
  final ApiClient _adminClient = ApiClient.admin;
  final ApiClient _busClient = ApiClient.bus;

  AuthUser? _currentUser;
  String? _currentAccessToken;
  String? _currentRefreshToken;
  VoidCallback? onSessionExpired;

  AuthUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  String? get accessToken => _currentAccessToken;

  Future<bool> validateSession() async {
    if (_currentAccessToken == null) {
      return false;
    }

    try {
      final response = await _adminClient.client.get(
        '/auth/validate',
        options: Options(
          headers: {'Authorization': 'Bearer $_currentAccessToken'},
        ),
      );

      if (response.statusCode == 200) return true;
      if (response.statusCode == 401) {
        await _handleInvalidSessionAfterValidate();
      }
      return false;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await _handleInvalidSessionAfterValidate();
        return false;
      }
      return false;
    }
  }

  Future<void> _handleInvalidSessionAfterValidate() async {
    try {
      await logout();
    } catch (_) {
      _clearCurrentSession();
    }
  }

  Future<void> login(String username, String password) async {
    final response = await _authClient.client.post(
      '/login',
      data: {'username': username, 'password': password},
      options: Options(extra: {'skipAuthRefresh': true}),
    );

    if (response.statusCode != 200) {
      throw Exception('Login failed with status ${response.statusCode}');
    }

    final data = response.data as Map<String, dynamic>?;
    if (data == null || data['accessToken'] == null) {
      throw Exception('Login response did not include accessToken');
    }

    _currentAccessToken = data['accessToken'] as String?;
    _currentRefreshToken = data['refreshToken'] as String?;
    _currentUser = AuthUser.fromJwt(_currentAccessToken!);
  }

  Future<void> logout() async {
    if (_currentRefreshToken == null) {
      _clearCurrentSession();
      return;
    }

    try {
      final response = await _sendLogoutRequest(_currentRefreshToken!);
      if (response.statusCode == 200 || response.statusCode == 403) {
        _clearCurrentSession();
        return;
      }
      if (response.statusCode == 401) {
        await _handleLogout401();
        return;
      }
      throw Exception('Logout failed with status ${response.statusCode}');
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await _handleLogout401();
        return;
      }
      if (error.response?.statusCode == 403) {
        _clearCurrentSession();
        return;
      }
      rethrow;
    }
  }

  Future<Response> _sendLogoutRequest(String refreshToken) {
    final headers = <String, dynamic>{};
    if (_currentAccessToken != null) {
      headers['Authorization'] = 'Bearer $_currentAccessToken';
    }

    return _authClient.client.post(
      '/logout',
      data: {'refreshToken': refreshToken},
      options: Options(
        headers: headers.isEmpty ? null : headers,
        extra: {'skipAuthRefresh': true},
      ),
    );
  }

  Future<void> _handleLogout401() async {
    try {
      await _performTokenRefresh();
    } catch (_) {
      _clearCurrentSession();
      return;
    }

    if (_currentRefreshToken == null) {
      _clearCurrentSession();
      return;
    }

    final retryResponse = await _sendLogoutRequest(_currentRefreshToken!);
    if (retryResponse.statusCode == 200 || retryResponse.statusCode == 403) {
      _clearCurrentSession();
      return;
    }

    throw Exception(
      'Logout retry failed with status ${retryResponse.statusCode}',
    );
  }

  void _clearCurrentSession() {
    _currentUser = null;
    _currentAccessToken = null;
    _currentRefreshToken = null;
  }

  void clearCurrentSession() {
    _clearCurrentSession();
  }

  Future<void> _performTokenRefresh() async {
    final refreshPayload = <String, dynamic>{};
    if (_currentUser != null) {
      refreshPayload['userId'] = _currentUser!.userId;
    }
    if (_currentRefreshToken != null) {
      refreshPayload['refreshToken'] = _currentRefreshToken;
    }

    final response = await _authClient.client.post(
      '/refresh',
      data: refreshPayload,
      options: Options(extra: {'skipAuthRefresh': true}),
    );

    if (response.statusCode != 200) {
      _currentUser = null;
      _currentAccessToken = null;
      _currentRefreshToken = null;
      throw Exception('Refresh failed with status ${response.statusCode}');
    }

    final data = response.data as Map<String, dynamic>?;
    if (data == null || data['accessToken'] == null) {
      _currentUser = null;
      _currentAccessToken = null;
      _currentRefreshToken = null;
      throw Exception('Refresh response missing accessToken');
    }

    _currentAccessToken = data['accessToken'] as String?;
    _currentRefreshToken = data['refreshToken'] as String?;
    _currentUser = AuthUser.fromJwt(_currentAccessToken!);
  }
}
