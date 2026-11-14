import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import 'api_client.dart';

const demoMode = bool.fromEnvironment('DEMO_MODE', defaultValue: true);

class AuthState {
  final User? user;
  final bool isLoading;

  const AuthState({this.user, this.isLoading = false});

  AuthState copyWith({Object? user = _unset, bool? isLoading}) {
    return AuthState(
      user: identical(user, _unset) ? this.user : user as User?,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._client) : super(const AuthState());

  final ApiClient _client;

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true);
    try {
      if (demoMode) {
        state = AuthState(
          user: User(
            uid: 'demo-customer',
            email: email.trim(),
            displayName: 'Demo Customer',
            role: UserRole.customer,
          ),
        );
        return;
      }
      final response = await _client.request(
        'POST',
        '/auth/login',
        data: {'email': email.trim(), 'password': password},
      );
      final body = response.data as Map<String, dynamic>;
      await _client.setToken(body['token'] as String);
      state =
          AuthState(user: User.fromJson(body['user'] as Map<String, dynamic>));
    } finally {
      if (state.isLoading) state = state.copyWith(isLoading: false);
    }
  }

  void setAuthenticatedUser(User user) {
    state = AuthState(user: user);
  }

  Future<void> logout() async {
    await _client.clearToken();
    state = const AuthState(user: null);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(apiClientProvider));
});

const _unset = Object();
