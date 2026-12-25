import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/shipment.dart';
import '../models/user.dart';
import 'api_client.dart';

class AuthState {
  const AuthState({this.user, this.isRestoring = false});

  final User? user;

  /// True while a saved session is being checked at launch.
  final bool isRestoring;

  bool get isCustomer => user?.role == UserRole.customer;
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._client) : super(const AuthState(isRestoring: true)) {
    _client.onSessionExpired = _expire;
    _restore();
  }

  final ApiClient _client;

  Future<void> _restore() async {
    final token = await _client.readToken();
    if (token == null) {
      if (mounted && state.isRestoring) state = const AuthState();
      return;
    }
    // Open straight away with the saved account. The server can take a minute
    // to wake up, and still checks the token on every request.
    final saved = await _client.readUser();
    if (saved != null && mounted && state.isRestoring) {
      state = AuthState(user: User.fromJson(saved));
    }
    try {
      final json = asJson((await _client.get('/auth/me'))['user']);
      // Ignore the answer if they signed out or switched account meanwhile.
      if (!mounted || await _client.readToken() != token) return;
      await _client.saveUser(json);
      if (mounted) state = AuthState(user: User.fromJson(json));
    } catch (_) {
      // Offline: keep the saved account. A rejected token was cleared already.
      if (mounted && state.isRestoring) state = const AuthState();
    }
  }

  void _expire() {
    _client.setToken(null);
    if (mounted) state = const AuthState();
  }

  Future<User> _signIn(Json body) async {
    await _client.setToken(body['token'] as String);
    final json = asJson(body['user']);
    await _client.saveUser(json);
    final user = User.fromJson(json);
    state = AuthState(user: user);
    return user;
  }

  Future<User> login(String email, String password) async => _signIn(
        await _client.post(
          '/auth/login',
          {'email': email.trim(), 'password': password},
          auth: false,
        ),
      );

  Future<void> register(String name, String email, String password) =>
      _client.post(
        '/auth/register',
        {'name': name.trim(), 'email': email.trim(), 'password': password},
        auth: false,
      );

  Future<User> verify(String email, String code) async => _signIn(
        await _client.post(
          '/auth/register/verify',
          {'email': email.trim(), 'code': code.trim()},
          auth: false,
        ),
      );

  Future<void> requestReset(String email) => _client
      .post('/auth/forgot-password', {'email': email.trim()}, auth: false);

  Future<void> resetPassword(String email, String code, String password) =>
      _client.post(
        '/auth/reset-password',
        {'email': email.trim(), 'code': code.trim(), 'password': password},
        auth: false,
      );

  Future<void> changePassword(String password) async {
    final body =
        await _client.post('/auth/change-password', {'newPassword': password});
    final json = asJson(body['user']);
    await _client.saveUser(json);
    state = AuthState(user: User.fromJson(json));
  }

  Future<void> logout() async {
    await _client.setToken(null);
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref.watch(apiClientProvider)),
);
