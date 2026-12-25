import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jb_best_logistics_mobile/services/api_client.dart';
import 'package:jb_best_logistics_mobile/services/auth_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const user = {
    'id': 'u1',
    'email': 'dana@example.com',
    'name': 'Dana Whitfield',
    'role': 'customer',
  };

  test('a saved session opens at once, before the server answers', () async {
    FlutterSecureStorage.setMockInitialValues(
        {'auth_token': 'saved', 'auth_user': jsonEncode(user)});
    final client = _FakeClient((path) => Future.delayed(
        const Duration(seconds: 30), () => {'user': user}));
    final auth = AuthNotifier(client);
    await pumpEventQueue();
    expect(auth.state.user?.email, 'dana@example.com');
    expect(auth.state.isRestoring, isFalse);
  });

  test('an unreachable server keeps the saved session', () async {
    FlutterSecureStorage.setMockInitialValues(
        {'auth_token': 'saved', 'auth_user': jsonEncode(user)});
    final auth = AuthNotifier(
        _FakeClient((_) async => throw const ApiException('offline')));
    await pumpEventQueue();
    expect(auth.state.isCustomer, isTrue);
  });

  test('sign-in is remembered and sign-out forgets it', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final client = _FakeClient((_) async => {'token': 't1', 'user': user});
    final auth = AuthNotifier(client);
    await pumpEventQueue();
    await auth.login('dana@example.com', 'sample-password');
    expect(await client.readUser(), user);
    await auth.logout();
    expect(await client.readUser(), isNull);
    expect(await client.readToken(), isNull);
  });
}

class _FakeClient extends ApiClient {
  _FakeClient(this.answer);

  final Future<Map<String, dynamic>> Function(String path) answer;

  @override
  Future<Map<String, dynamic>> get(String path, {bool auth = true}) =>
      answer(path);

  @override
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body,
          {bool auth = true}) =>
      answer(path);
}
