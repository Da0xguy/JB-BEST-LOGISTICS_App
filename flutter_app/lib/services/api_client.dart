import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://jb-best-logistics-r769.onrender.com/api',
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(client.dispose);
  return client;
});

class ApiClient {
  ApiClient()
      : _dio = Dio(BaseOptions(
          baseUrl: apiBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          headers: {'Content-Type': 'application/json'},
        ));

  static const _tokenKey = 'auth_token';
  static const _storage = FlutterSecureStorage();
  final Dio _dio;

  Future<void> setToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<Map<String, dynamic>> register({
    required String email,
    required String name,
    required String password,
  }) async {
    final response = await request(
      'POST',
      '/auth/register',
      data: {'email': email.trim(), 'name': name.trim(), 'password': password},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> verifyRegistration({
    required String email,
    required String code,
  }) async {
    final response = await request(
      'POST',
      '/auth/register/verify',
      data: {'email': email.trim(), 'code': code.trim()},
    );
    final body = Map<String, dynamic>.from(response.data as Map);
    await setToken(body['token'] as String);
    return body;
  }

  Future<Response<dynamic>> request(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    bool authenticated = false,
  }) async {
    final token = authenticated ? await _storage.read(key: _tokenKey) : null;
    try {
      return await _dio.request(
        path,
        data: data,
        queryParameters: queryParameters,
        options: Options(
          method: method,
          headers: token == null ? null : {'Authorization': 'Bearer $token'},
        ),
      );
    } on DioException catch (error) {
      final response = error.response;
      final responseData = response?.data;
      final message = responseData is Map<String, dynamic>
          ? (responseData['error']?.toString() ?? 'Request failed')
          : response?.statusCode == 404
              ? 'The deployed logistics API route was not found (404).'
              : response == null
                  ? 'Unable to reach the logistics service.'
                  : 'The logistics service returned HTTP ${response.statusCode}.';
      throw ApiException(message, response?.statusCode);
    }
  }

  void dispose() => _dio.close();
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}
