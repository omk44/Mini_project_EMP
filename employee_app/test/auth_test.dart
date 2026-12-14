import 'dart:convert';

import 'package:employee_app/features/auth/data/auth_repository.dart';
import 'package:employee_app/features/auth/business/auth_service.dart';
import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/auth/data/auth_api_service.dart';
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

      final result = await AuthApiService(apiClient)
          .login(email: 'hr@example.test', password: 'ExamplePassword123!');
      apiClient.close();

      expect(result.user.isHr, isTrue);
      expect(result.user.email, 'hr@example.test');
    },
  );

  test('expired saved sessions are removed during restoration', () async {
    final store = _MemoryTokenStorage(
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

AuthResponse _session({DateTime? expiresAtUtc}) => AuthResponse(
  accessToken: 'access-token',
  expiresAtUtc:
      expiresAtUtc ?? DateTime.now().toUtc().add(const Duration(minutes: 30)),
  user: const AuthUser(
    userId: '00000000-0000-4000-8000-000000000001',
    email: 'hr@example.test',
    accountType: AuthUser.hrAccount,
    employeeId: null,
  ),
);

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this.session);

  final AuthResponse session;

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async => session;
}

class _MemoryTokenStorage implements TokenStorage {
  _MemoryTokenStorage([this.session]);

  AuthResponse? session;

  @override
  Future<void> clearSession() async {
    session = null;
  }

  @override
  Future<String?> readAccessToken() async => session?.accessToken;

  @override
  Future<AuthResponse?> readSession() async => session;

  @override
  Future<void> saveSession(AuthResponse value) async {
    session = value;
  }
}
