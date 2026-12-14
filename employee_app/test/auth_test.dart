import 'dart:convert';

import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/features/auth/data_sources/auth_api_data_source.dart';
import 'package:employee_app/features/auth/logic/auth_service.dart';
import 'package:employee_app/features/auth/models/auth_session.dart';
import 'package:employee_app/features/auth/repositories/auth_repository.dart';
import 'package:employee_app/features/auth/repositories/auth_session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'login maps the API session and sends the expected credentials',
    () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/auth/login');
        expect(jsonDecode(request.body), {
          'email': 'hr@example.test',
          'password': 'ExamplePassword123!',
        });

        return http.Response(
          jsonEncode(_session().toJson()),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final apiClient = ApiClient(
        client: client,
        baseUri: Uri.parse('https://example.test/api/'),
      );

      final result = await AuthApiDataSource(apiClient)
          .login(email: 'hr@example.test', password: 'ExamplePassword123!');
      apiClient.close();

      expect(result.user.isHr, isTrue);
      expect(result.user.email, 'hr@example.test');
    },
  );

  test('expired saved sessions are removed during restoration', () async {
    final store = _MemorySessionStore(
      _session(
        expiresAtUtc: DateTime.now().toUtc().subtract(
          const Duration(minutes: 1),
        ),
      ),
    );
    final service = AuthService(_FakeAuthRepository(_session()), store);

    expect(await service.restoreSession(), isNull);
    expect(store.session, isNull);
  });

  test(
    'API client sends bearer token and invokes unauthorized handler',
    () async {
      var unauthorizedCalls = 0;
      final client = MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer access-token');
        return http.Response('{"title":"Unauthorized"}', 401);
      });
      final apiClient = ApiClient(
        client: client,
        baseUri: Uri.parse('https://example.test/api/'),
        accessTokenProvider: () async => 'access-token',
        onUnauthorized: () async => unauthorizedCalls++,
      );

      final response = await apiClient.get('employees');
      apiClient.close();

      expect(response.statusCode, 401);
      expect(unauthorizedCalls, 1);
    },
  );
}

AuthSession _session({DateTime? expiresAtUtc}) => AuthSession(
  accessToken: 'access-token',
  expiresAtUtc:
      expiresAtUtc ?? DateTime.now().toUtc().add(const Duration(minutes: 30)),
  user: const AuthUser(
    userId: '00000000-0000-4000-8000-000000000001',
    email: 'hr@example.test',
    roles: ['HR'],
    employeeId: null,
  ),
);

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.session);

  final AuthSession session;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async => session;
}

class _MemorySessionStore implements AuthSessionStore {
  _MemorySessionStore(this.session);

  AuthSession? session;

  @override
  Future<void> clearSession() async {
    session = null;
  }

  @override
  Future<String?> readAccessToken() async => session?.accessToken;

  @override
  Future<AuthSession?> readSession() async => session;

  @override
  Future<void> saveSession(AuthSession value) async {
    session = value;
  }
}
