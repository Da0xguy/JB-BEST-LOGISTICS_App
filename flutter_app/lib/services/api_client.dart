import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/shipment.dart';
import 'demo_server.dart';

const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://jb-best-logistics-r769.onrender.com/api',
);

/// `--dart-define=DEMO_MODE=true` runs the app on sample data, offline.
const demoMode = bool.fromEnvironment('DEMO_MODE');

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(demo: demoMode ? DemoServer() : null);
  ref.onDispose(client.dispose);
  return client;
});

class ApiException implements Exception {
  const ApiException(this.message, [this.statusCode, this.code]);

  final String message;
  final int? statusCode;
  final String? code;

  bool get isOffline => statusCode == null;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({this.demo})
      : _dio = Dio(BaseOptions(
          baseUrl: apiBaseUrl,
          connectTimeout: const Duration(seconds: 20),
          // The API host sleeps when idle and can take a while to wake up.
          receiveTimeout: const Duration(seconds: 60),
          headers: {'Content-Type': 'application/json'},
        ));

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';
  static const _storage = FlutterSecureStorage();

  final Dio _dio;
  final DemoServer? demo;
  String? _token;
  bool _tokenLoaded = false;

  /// Called when the server rejects the saved session.
  void Function()? onSessionExpired;

  Future<String?> readToken() async {
    if (demo != null) return _token;
    if (!_tokenLoaded) {
      try {
        _token = await _storage.read(key: _tokenKey);
      } catch (_) {
        // Unreadable keystore, for example after a restore: sign in again.
        _token = null;
      }
      _tokenLoaded = true;
    }
    return _token;
  }

  Future<void> setToken(String? token) async {
    _token = token;
    _tokenLoaded = true;
    if (demo != null) return;
    if (token == null) {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _userKey);
    } else {
      await _storage.write(key: _tokenKey, value: token);
    }
  }

  /// The account last seen with the saved token, so the app can open signed in
  /// while the server wakes up.
  Future<Json?> readUser() async {
    if (demo != null) return null;
    try {
      final saved = await _storage.read(key: _userKey);
      return saved == null ? null : asJson(jsonDecode(saved));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveUser(Json user) async {
    if (demo != null) return;
    await _storage.write(key: _userKey, value: jsonEncode(user));
  }

  Future<Json> get(String path, {bool auth = true}) =>
      _send('GET', path, auth: auth);
  Future<Json> post(String path, Json body, {bool auth = true}) =>
      _send('POST', path, body: body, auth: auth);
  Future<Json> put(String path, Json body) => _send('PUT', path, body: body);
  Future<Json> patch(String path, Json body) =>
      _send('PATCH', path, body: body);
  Future<Json> delete(String path) => _send('DELETE', path);

  Future<Json> _send(
    String method,
    String path, {
    Json? body,
    bool auth = true,
  }) async {
    final token = auth ? await readToken() : null;
    if (demo != null) {
      return demo!.handle(method, path, body ?? const {}, token);
    }
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        options: Options(
          method: method,
          headers: token == null ? null : {'Authorization': 'Bearer $token'},
        ),
      );
      return asJson(response.data);
    } on DioException catch (error) {
      throw _translate(error, sentToken: token != null);
    }
  }

  ApiException _translate(DioException error, {required bool sentToken}) {
    final response = error.response;
    if (response == null) {
      return const ApiException(
          'Can’t reach JB & Best right now. Check your connection and try again.');
    }
    final status = response.statusCode;
    if (status == 401 && sentToken) onSessionExpired?.call();
    final body = asJson(response.data);
    final message = asText(body['error']);
    return ApiException(
      message.isNotEmpty
          ? message
          : status == 429
              ? 'Too many requests. Wait a few minutes and try again.'
              : 'Something went wrong on our side. Try again in a moment.',
      status,
      body['code'] as String?,
    );
  }

  void dispose() => _dio.close();
}
